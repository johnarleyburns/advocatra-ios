// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// Shows a document, then either gives it out unsigned for ink, or takes the
/// signatures here and files the result.
struct SignAndFileView: View {
    let model: AppModel
    let clientId: String
    let matterId: String?
    let title: String
    let type: CaseDocumentType
    let clientSigner: String
    /// Nil when only the client signs.
    let practitioner: String?
    let statement: String
    let note: String?
    /// Makes the PDF with the client's and the practitioner's marks.
    let make: (SignedMark?, SignedMark?) -> Data?

    @State private var clientMark: SignedMark?
    @State private var practitionerMark: SignedMark?
    @State private var pdf: Data?
    @State private var signer: Signer?
    @State private var filed = false
    @State private var problem: String?

    private enum Signer: String, Identifiable {
        case client, practitioner
        var id: String { rawValue }
    }

    private var isSigned: Bool { clientMark != nil && (practitioner == nil || practitionerMark != nil) }

    var body: some View {
        VStack(spacing: 0) {
            if let pdf { PDFPreview(data: pdf) } else { ProgressView().frame(maxHeight: .infinity) }
            VStack(spacing: 12) {
                if let problem { Text(problem).foregroundStyle(.red) }
                if let note { Text(note).font(.footnote).foregroundStyle(.secondary) }
                if filed {
                    Label("Signed and filed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                } else if isSigned {
                    Button("File with the Client", action: file).buttonStyle(.borderedProminent)
                } else {
                    HStack {
                        signButton("\(clientSigner) signs", .client, clientMark)
                        if practitioner != nil { signButton("You sign", .practitioner, practitionerMark) }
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
            SignaturePad(name: who == .client ? clientSigner : practitioner ?? "", statement: statement) { signature in
                let mark = SignedMark(signature: signature, day: model.today)
                if who == .client { clientMark = mark } else { practitionerMark = mark }
                refresh()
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

    private func refresh() { pdf = make(clientMark, practitionerMark) }

    private func file() {
        guard let pdf else { return }
        filed = model.addDocument(
            pdf: pdf, title: "\(title), signed \(CaseDay.american(model.today))", type: type, clientId: clientId,
            matterId: matterId, taxYear: nil)
        // The front page's alert cannot show over this sheet.
        problem = model.saveError
        model.saveError = nil
    }
}
