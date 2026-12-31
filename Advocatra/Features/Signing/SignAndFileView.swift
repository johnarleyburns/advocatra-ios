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
                                model: model, title: "Text to the Client to Sign", clientId: clientId, text: textToSign(clientSigner), paper: (title, pdf), sent: fileSent)
                        }
                        Button("Email to the Client to Sign", systemImage: "envelope") { emailing = true }.disabled(pdf == nil)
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
            if isSigned, !filed {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Start Over") {
                        clientMark = nil
                        practitionerMark = nil
                        refresh()
                    }
                }
            }
        }
        .sheet(item: $signer) { who in
            SignaturePad(name: (who == .client ? clientSigner : practitioner) ?? "", statement: statement) { signature in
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
            signer = who
        } label: {
            Label(label, systemImage: mark == nil ? "signature" : "checkmark").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .disabled(mark != nil || pdf == nil)
    }

    private func textToSign(_ signer: String) -> String {
        let name = model.records.practice.name
        let form = title.hasPrefix("Form 2848") ? "f2848" : title.hasPrefix("Form 8821") ? "f8821" : nil
        return form.flatMap { FormText.sign($0, client: signer, isJoint: false, practitioner: name) }
            ?? FormText.sign(paper: title, client: signer, practitioner: name)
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
