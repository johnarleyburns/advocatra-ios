// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import MessageUI
import SwiftUI
import UIKit

/// Opens Messages with the words, and a PDF if there is one. He reads it and taps Send there. Where there is no Messages, he picks an app.
struct TextToClientButton: View {
    let model: AppModel
    let title: String
    let clientId: String
    let text: String
    var paper: (name: String, pdf: Data)?
    /// A form with a tax number does not go unlocked through another app.
    var hasTaxNumber = false
    /// What has to be done before it goes. Whoever does it then sets `goesNow`.
    var first: (() -> Void)?
    var goesNow: Binding<Bool> = .constant(false)
    var sent: () -> Void = {}
    @State private var isAsking = false
    @State private var writing: Outgoing?
    @State private var failed = false
    @State private var needsPhone = false

    private struct Outgoing: Identifiable {
        let id = UUID()
        /// Only without Messages.
        let file: SharedPDF?
    }

    private var hasMessages: Bool { MFMessageComposeViewController.canSendText() && (paper == nil || MFMessageComposeViewController.canSendAttachments()) }

    var body: some View {
        Button(title, systemImage: "message") {
            if let first { first() } else { begin() }
        }
        .onChange(of: goesNow.wrappedValue) { _, now in
            guard now else { return }
            goesNow.wrappedValue = false
            begin()
        }
        .confirmationDialog("Is your conversation with this client encrypted?", isPresented: $isAsking, titleVisibility: .visible) {
            Button("Yes, It Is Blue or Shows a Lock") { write() }
        } message: {
            Text(
                "Look at the conversation in Messages first. Green without a lock can be read on its way, and this paper may have a tax number on it. "
                    + "Then use a locked PDF by email instead.")
        }
        .alert("Messages is not on this device", isPresented: $needsPhone) {
        } message: {
            Text("This form has a tax number on it, and another app could send it without protection. Send it from your iPhone.")
        }
        .alert("The PDF could not be prepared", isPresented: $failed) {
        } message: {
            Text("Is this device full?")
        }
        .sheet(item: $writing) { message in
            if hasMessages {
                MessageComposer(to: model.records.taxpayer(clientId)?.phones.first, text: text, paper: paper) { went in
                    writing = nil
                    if went { sent() }
                }
                .ignoresSafeArea()
            } else {
                ShareSheet(items: (message.file.map { [$0.url] } ?? []) + [text]) { went in
                    writing = nil
                    if went { sent() }
                }
                .presentationDetents([.medium, .large])
                .onDisappear { message.file?.remove() }
            }
        }
    }

    private func begin() {
        if paper == nil { return write() }
        if hasTaxNumber, !hasMessages { needsPhone = true } else { isAsking = true }
    }

    private func write() {
        guard let paper, !hasMessages else { return writing = Outgoing(file: nil) }
        guard let file = SharedPDF(paper.pdf, name: paper.name) else { return failed = true }
        writing = Outgoing(file: file)
    }
}

private struct MessageComposer: UIViewControllerRepresentable {
    let to: String?
    let text: String
    let paper: (name: String, pdf: Data)?
    let done: (Bool) -> Void

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let message = MFMessageComposeViewController()
        message.messageComposeDelegate = context.coordinator
        if let to { message.recipients = [to] }
        message.body = text
        if let paper { message.addAttachmentData(paper.pdf, typeIdentifier: "com.adobe.pdf", filename: "\(paper.name).pdf") }
        return message
    }

    func updateUIViewController(_ message: MFMessageComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    @MainActor
    final class Coordinator: NSObject, @MainActor MFMessageComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }

        func messageComposeViewController(_ message: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            done(result == .sent)
        }
    }
}

/// Asks the client for papers, and says what to do with what comes back.
struct AskByTextView: View {
    let model: AppModel
    let clientId: String
    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Message") { TextField("Message", text: $text, axis: .vertical).lineLimit(8...30) }
                Section {
                    TextToClientButton(model: model, title: "Text It to the Client", clientId: clientId, text: text) { dismiss() }
                    SourceRow(source: FormText.messages)
                } footer: {
                    Text("Messages opens with it, and you tap Send there.")
                }
                Section {
                    NumberedSteps(FormText.receiving)
                } header: {
                    Text("When they answer")
                } footer: {
                    Text(
                        "Copies stay in the client's Photos and backups. If the conversation is green without a lock, meet in person, or use another way "
                            + "that is encrypted, from a company in the United States.")
                }
            }
            .myInfo(model)
            .navigationTitle("Ask for Documents")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { if text.isEmpty { text = FormText.documents(clientId: clientId, in: model.records) } }
        }
    }
}

/// Who signs this form, how, and where it goes.
struct SignAndSendView: View {
    let model: AppModel
    let clientId: String
    let matterId: String?
    /// The id in `FormCatalog`, or "f2848" or "f8821".
    let form: String
    /// Nil before it is filled in.
    var pdf: Data?
    @State private var isChecking = false
    @State private var isWaiting = false
    @Environment(\.dismiss) private var dismiss

    private var name: String { form == "f8821" ? "Form 8821" : FormPaper.form(form).name }

    var body: some View {
        NavigationStack {
            Form {
                if let handling = FormHandling.of(form), let client = model.records.taxpayer(clientId) {
                    if client.isStudy { Section { Label("An invented client. Do not send the IRS anything for them.", systemImage: "graduationcap") } }
                    Section("Who signs") {
                        Text(handling.who)
                        if let note = handling.note { Text(note) }
                    }
                    if !handling.signing.isEmpty { signature(handling, client) }
                    Section {
                        NumberedSteps(handling.send)
                        ForEach(handling.links) { SourceRow(source: $0) }
                        if let source = FormCatalog.form(form)?.source { SourceRow(source: LawSource(label: name, title: "The official blank", url: source)) }
                    } header: {
                        Text("Where it goes")
                    } footer: {
                        Text("Advocatra sends nothing. Read on December 30, 2026: look at the form or its instructions before you rely on an address.")
                    }
                    if let matterId {
                        Section {
                            ForEach([FormState.signed, .sent], id: \.self) { state in
                                Button("Mark as \(state.title)", systemImage: "checkmark") {
                                    if model.save({ $0.mark(form, state, matterId: matterId) }) { dismiss() }
                                }
                            }
                        }
                    }
                }
            }
            .myInfo(model)
            .navigationTitle("Sign and Send \(name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .sheet(isPresented: $isChecking) { IdentityCheckView(model: model, clientId: clientId).presentationSizing(.page) }
        }
    }

    private func signature(_ handling: FormHandling, _ client: Taxpayer) -> some View {
        Section {
            NumberedSteps(handling.signing)
            if isWaiting {
                Label("Sent. It waits under Documents for the signed copy.", systemImage: "hourglass").foregroundStyle(Color.attention)
            } else if let text = FormText.sign(form, client: client.name, isJoint: client.spouse != nil, practitioner: model.records.practice.name) {
                if let pdf {
                    TextToClientButton(model: model, title: "Text It to the Client", clientId: clientId, text: text, paper: (name, pdf), hasTaxNumber: true) {
                        isWaiting = model.addDocument(
                            pdf: pdf, title: SigningEmail.title(name, day: model.today), type: .form, clientId: clientId, matterId: matterId, taxYear: nil,
                            awaitingSignature: true)
                    }
                } else {
                    Text("Fill in the form first. Then text it to the client from its page.").foregroundStyle(Color.quiet)
                }
            }
            if handling.ink == .upload || handling.ink == .eFile {
                Button("Check Their Identity", systemImage: "person.text.rectangle") { isChecking = true }
            }
            SourceRow(source: FormHandling.manual)
        } header: {
            Text("Getting the signature")
        }
    }
}

/// What the IRS wants to have been looked at when somebody he does not know signs from a distance. Kept with the client.
struct IdentityCheckView: View {
    let model: AppModel
    let clientId: String
    @State private var photoId = ""
    @State private var compared = IdentityCheck.Comparison.videoCall
    @State private var secondPaper = ""
    @State private var hasRecordedDetails = false
    @Environment(\.dismiss) private var dismiss

    private var check: IdentityCheck {
        IdentityCheck(day: model.today, photoId: photoId.trimmed, compared: compared, secondPaper: secondPaper.trimmed, hasRecordedDetails: hasRecordedDetails)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let done = model.records.taxpayer(clientId)?.identityCheck {
                    Section {
                        Label(done.summary, systemImage: "checkmark.circle.fill")
                        Button("Delete This Check", role: .destructive) { model.save { $0.setIdentityCheck(nil, clientId: clientId) } }
                    }
                }
                Section {
                    TextField("Such as Texas driver's license", text: $photoId)
                    Picker("Face compared", selection: $compared) {
                        ForEach(IdentityCheck.Comparison.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.navigationLink)
                } header: {
                    Text("Photo ID you looked at")
                } footer: {
                    Text("Issued by a government. Write which one, not its number.")
                }
                Section {
                    TextField("Such as IRS notice or tax return", text: $secondPaper)
                    Toggle("Name, tax number, address and date of birth are in the client's details, and match", isOn: $hasRecordedDetails)
                } header: {
                    Text("Second paper")
                } footer: {
                    Text("Another paper with the name, address and number, such as a tax return, an IRS notice, a Social Security card or a utility bill.")
                }
                Section {
                    Button("Save the Check") { if model.save({ $0.setIdentityCheck(check, clientId: clientId) }) { dismiss() } }.disabled(!check.isComplete)
                    SourceRow(source: TaxProAccount.upload)
                } footer: {
                    Text(
                        "The IRS asks for this when a client you have no relationship with signs Form 2848 or 8821 electronically from a distance, and recommends it "
                            + "otherwise. File copies of the papers under Documents: you have to keep a record of them.")
                }
            }
            .myInfo(model)
            .navigationTitle("Identity Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
