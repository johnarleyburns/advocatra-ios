// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// Shows a document, then either gives it out unsigned for ink, or takes the
/// signatures here and files the result.
struct SignAndFileView: View {
    let model: AppModel
    let clientId: String
    let matterId: String?
    let title: String
    let type: CaseDocumentType
    /// Nil when only the practitioner signs.
    let clientSigner: String?
    /// Nil when only the client signs.
    let practitioner: String?
    let statement: String
    let note: String?
    var isPrivate = false
    /// Gets the id of the document.
    var onFiled: (String) -> Void = { _ in }
    /// Makes the PDF with the client's and the practitioner's marks.
    let make: (SignedMark?, SignedMark?) -> Data?

    @State private var clientMark: SignedMark?
    @State private var practitionerMark: SignedMark?
    @State private var pdf: Data?
    @State private var signer: Signer?
    @State private var filed = false
    @State private var emailing = false
    @State private var emailed = false
    @State private var problem: String?
    /// Where it goes once he has signed.
    @State private var route: Route?
    @State private var isAsking = false
    @State private var textsNow = false
    @State private var keepsSignature = true

    private enum Route { case text, email }

    private enum Signer: String, Identifiable {
        case client, practitioner
        var id: String { rawValue }
    }

    private var isSigned: Bool { (clientSigner == nil || clientMark != nil) && (practitioner == nil || practitionerMark != nil) }

    var body: some View {
        VStack(spacing: 0) {
            if let pdf { PDFPreview(data: pdf) } else { ProgressView().frame(maxHeight: .infinity) }
            VStack(spacing: 12) {
                if let problem { ProblemText(problem) }
                if let note { Text(note).font(.footnote).foregroundStyle(Color.quiet) }
                if filed {
                    Label("Signed and filed", systemImage: "checkmark.circle.fill").foregroundStyle(Color.good)
                } else if emailed {
                    Label("Sent. It waits under Documents for the signed copy.", systemImage: "hourglass").foregroundStyle(Color.attention)
                } else if isSigned {
                    Button("File with the Client", action: file).mainAction()
                } else {
                    HStack {
                        if let clientSigner { signButton("\(clientSigner) signs", .client, clientMark) }
                        if practitioner != nil { signButton("You sign", .practitioner, practitionerMark) }
                    }
                    if clientSigner != nil, clientMark == nil {
                        if let pdf, let clientSigner {
                            TextToClientButton(
                                model: model, title: before == .sign ? "Sign and Text to the Client" : "Text to the Client to Sign", clientId: clientId, text: textToSign(clientSigner), paper: (title, pdf), hasTaxNumber: type == .authorization,
                                first: before == .send ? nil : { prepare(.text) }, goesNow: $textsNow, sent: fileSent)
                        }
                        Button(before == .sign ? "Sign and Email to the Client" : "Email to the Client to Sign", systemImage: "envelope") { prepare(.email) }.disabled(pdf == nil)
                    }
                }
            }
            .padding()
        }
        .myInfo(model)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isSigned && !filed)
        .toolbar {
            if let pdf {
                ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: pdf, name: title) }
            }
            if clientMark != nil || practitionerMark != nil, !filed, !emailed {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Start Over") {
                        clientMark = nil
                        practitionerMark = nil
                        refresh()
                    }
                }
            }
        }
        .confirmationDialog("You have not signed yet", isPresented: $isAsking, titleVisibility: .visible) {
            Button("Sign Now, Then Send") { sign() }
            Button("Send Without My Signature") { go() }
            Button("Cancel", role: .cancel) { route = nil }
        } message: {
            Text("Signed on this screen, the IRS takes it only as an upload. To fax or mail it, send it without your signature and sign in ink later.")
        }
        // Closed without a signature, nothing goes out.
        .sheet(item: $signer, onDismiss: { if practitionerMark != nil { go() } else { route = nil } }) { who in
            SignaturePad(
                name: (who == .client ? clientSigner : practitioner) ?? "", statement: statement, keeps: who == .practitioner ? $keepsSignature : nil
            ) { signature in
                if who == .practitioner, keepsSignature { model.save { $0.practice.signature = signature.forKeeping } }
                let mark = SignedMark(signature: signature, day: model.today)
                if who == .client { clientMark = mark } else { practitionerMark = mark }
                refresh()
            }
        }
        .sheet(isPresented: $emailing) {
            if let pdf, let clientSigner {
                EmailToSignView(
                    model: model, clientId: clientId, paper: title, signer: clientSigner, pdf: pdf, hasTaxNumber: type == .authorization,
                    lacksHisSignature: practitioner != nil && practitionerMark == nil, sent: fileSent
                )
                .presentationSizing(.page)
            }
        }
        .task { refresh() }
    }

    private func signButton(_ label: String, _ who: Signer, _ mark: SignedMark?) -> some View {
        Button {
            if who == .practitioner { sign() } else { signer = who }
        } label: {
            Label(label, systemImage: mark == nil ? "signature" : "checkmark").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .disabled(mark != nil || pdf == nil)
    }

    private var before: BeforeSending {
        .next(practitionerSigns: practitioner != nil, hasSigned: practitionerMark != nil, goesToIRS: type == .authorization)
    }

    /// His signature and its date come first, because the client gets the paper as it is now.
    private func prepare(_ route: Route) {
        self.route = route
        switch before {
        case .send: go()
        case .sign: sign()
        case .ask: isAsking = true
        }
    }

    /// With the signature he keeps, or on the pad if there is none yet.
    private func sign() {
        guard let signature = model.records.practice.signature else { return signer = .practitioner }
        practitionerMark = SignedMark(signature: signature, day: model.today)
        refresh()
        go()
    }

    private func go() {
        switch route {
        case .text: textsNow = true
        case .email: emailing = true
        case nil: break
        }
        route = nil
    }

    private func textToSign(_ signer: String) -> String {
        let name = model.records.practice.name
        let form = title.hasPrefix("Form 2848") ? "f2848" : title.hasPrefix("Form 8821") ? "f8821" : nil
        return form.flatMap { FormText.sign($0, client: signer, isJoint: false, practitioner: name) }
            ?? FormText.sign(paper: title, client: signer, practitioner: name, hasSigned: practitionerMark != nil)
    }

    private func refresh() { pdf = make(clientMark, practitionerMark) }

    /// What went out is kept as it was, and waits for the copy that comes back.
    private func fileSent() {
        guard let pdf else { return }
        emailed = model.addDocument(
            pdf: pdf, title: SigningEmail.title(title, day: model.today), type: type, clientId: clientId, matterId: matterId,
            taxYear: nil, isPrivate: isPrivate, awaitingSignature: true)
        problem = model.saveError
        model.saveError = nil
    }

    private func file() {
        guard let pdf else { return }
        let before = Set(model.records.documents.map(\.id))
        filed = model.addDocument(
            pdf: pdf, title: "\(title), signed \(CaseDay.american(model.today))", type: type, clientId: clientId,
            matterId: matterId, taxYear: nil, isPrivate: isPrivate)
        if filed, let id = model.records.documents.first(where: { !before.contains($0.id) })?.id { onFiled(id) }
        // The front page's alert cannot show over this sheet.
        problem = model.saveError
        model.saveError = nil
    }
}
