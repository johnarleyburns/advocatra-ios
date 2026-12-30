// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import AdvocatraStorage
import MessageUI
import SwiftUI
import UIKit

/// Sends a paper to the client to sign. The Mail app shows the finished email and sends it when he taps Send there.
struct EmailToSignView: View {
    let model: AppModel
    let clientId: String
    let paper: String
    let signer: String
    let pdf: Data
    /// IRS forms carry the client's number, so they only travel locked.
    let hasTaxNumber: Bool
    /// He signs too, and has not yet.
    let lacksHisSignature: Bool
    let sent: () -> Void

    @State private var address = ""
    @State private var isLocked = false
    @State private var password = PaperPassword(random: SystemCryptography().randomBytes(PaperPassword.randomBytes)).text
    @State private var text = ""
    @State private var writing: Outgoing?
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    private struct Outgoing: Identifiable {
        let id = UUID()
        let data: Data
        /// Only for another app than Mail.
        let file: SharedPDF?
    }

    private var usesProton: Bool { model.records.practice.offersProtonMail }

    private var email: SigningEmail {
        SigningEmail(paper: paper, signer: signer, practice: model.records.practice, isLocked: isLocked, hasTaxNumber: hasTaxNumber)
    }

    var body: some View {
        NavigationStack {
            Form {
                if lacksHisSignature {
                    Section {
                        Label("You have not signed yet. To send it with your signature, go back and tap You sign first.", systemImage: "signature")
                    }
                }
                Section("To") {
                    TextField("Email address", text: $address)
                        .keyboardType(.emailAddress).textContentType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                Section {
                    if !hasTaxNumber { Toggle("Lock with a password", isOn: $isLocked) }
                    if isLocked {
                        LabeledContent("Password") { Text(password).monospaced().textSelection(.enabled) }
                        Button("Copy Password", systemImage: "doc.on.doc") { PaperPassword.copy(password) }
                    }
                } footer: {
                    if isLocked {
                        Text(
                            (hasTaxNumber ? "This form has a tax number on it, so it goes locked. " : "")
                                + "Give the client the password by phone or text message, not in this email. "
                                + (usesProton ? "It stays the same for every message to this client." : "It is not kept, so note it now."))
                    } else {
                        Text("An email can be read on its way. Lock the paper if something in it is sensitive.")
                    }
                }
                Section("Message") { TextField("Message", text: $text, axis: .vertical).lineLimit(8...30) }
                if let problem { ProblemText(problem) }
                Section {
                    if MFMailComposeViewController.canSendMail() { Button("Open in Mail", systemImage: "envelope") { write(inMail: true) } }
                    Button(usesProton ? "Proton Mail or Another App" : "Use Another App", systemImage: "square.and.arrow.up") { write(inMail: false) }
                } footer: {
                    Text(
                        "For another app, the address and the message are copied, ready to paste."
                            + (usesProton
                                ? " In Proton Mail, tap the lock and set the same password for the message, so that the client can reply securely."
                                : hasTaxNumber ? " One with secure messages, such as Proton Mail, lets the client reply securely with the signed form." : ""))
                }
            }
            .myInfo(model)
            .navigationTitle("Email to Sign")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear {
                guard text.isEmpty else { return }
                address = model.records.taxpayer(clientId)?.emails.first ?? ""
                isLocked = hasTaxNumber
                if usesProton { password = model.secureMailPassword(of: clientId) }
                text = email.body
            }
            .onChange(of: isLocked) { old, _ in
                // Only the standard words follow the switch, never his own.
                let before = SigningEmail(
                    paper: paper, signer: signer, practice: model.records.practice, isLocked: old, hasTaxNumber: hasTaxNumber)
                if text == before.body { text = email.body }
            }
            .sheet(item: $writing) { mail in
                if let file = mail.file {
                    ShareSheet(items: [file.url]) { finish($0) }
                        .presentationDetents([.medium, .large])
                        .onDisappear { file.remove() }
                } else {
                    MailComposer(to: address.trimmed, subject: email.subject, text: text, pdf: mail.data, name: "\(paper).pdf") { result in
                        switch result {
                        case .sent, .saved: finish(true)
                        case .cancelled: finish(false)
                        default:
                            finish(false)
                            problem = "Mail could not send it. Nothing was filed."
                        }
                    }
                    .ignoresSafeArea()
                }
            }
        }
    }

    private func write(inMail: Bool) {
        problem = nil
        guard address.trimmed.contains("@") else { return problem = "Write the client's email address." }
        if usesProton, isLocked, !model.save({ $0.setSecureMailPassword(password, clientId: clientId) }) {
            return problem = "The password could not be saved."
        }
        guard let data = isLocked ? PDFLock.lock(pdf, password: password) : pdf else { return problem = "The PDF could not be locked." }
        if inMail {
            writing = Outgoing(data: data, file: nil)
        } else if let file = SharedPDF(data, name: paper) {
            UIPasteboard.general.string = "\(address.trimmed)\n\n\(text)"
            writing = Outgoing(data: data, file: file)
        } else {
            problem = "The PDF could not be prepared. Is this device full?"
        }
    }

    private func finish(_ went: Bool) {
        writing = nil
        guard went else { return }
        sent()
        dismiss()
    }
}

private struct MailComposer: UIViewControllerRepresentable {
    let to: String
    let subject: String
    let text: String
    let pdf: Data
    let name: String
    let done: (MFMailComposeResult) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let mail = MFMailComposeViewController()
        mail.mailComposeDelegate = context.coordinator
        mail.setToRecipients([to])
        mail.setSubject(subject)
        mail.setMessageBody(text, isHTML: false)
        mail.addAttachmentData(pdf, mimeType: "application/pdf", fileName: name)
        return mail
    }

    func updateUIViewController(_ mail: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    @MainActor
    final class Coordinator: NSObject, @MainActor MFMailComposeViewControllerDelegate {
        let done: (MFMailComposeResult) -> Void
        init(done: @escaping (MFMailComposeResult) -> Void) { self.done = done }

        func mailComposeController(_ mail: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: (any Error)?) {
            done(result)
        }
    }
}
