// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraStorage
import SwiftUI
import UIKit

/// Asks the client for documents, or sends one, in a message with a password that the owner sends from Proton Mail.
struct SecureMailView: View {
    let model: AppModel
    let clientId: String
    /// Nil asks for documents.
    var paper: (name: String, pdf: Data)?

    @State private var address = ""
    @State private var password = ""
    @State private var text = ""
    @State private var sharing: Outgoing?
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    private struct Outgoing: Identifiable {
        let id = UUID()
        let file: SharedPDF?
    }

    var body: some View {
        NavigationStack {
            Form {
                if model.records.taxpayer(clientId)?.isStudy == true {
                    Section { Label("An invented client. Write your own address to try it.", systemImage: "graduationcap") }
                }
                Section("To") {
                    if address.isEmpty {
                        Text("No email address in the client's details").foregroundStyle(Color.quiet)
                    } else {
                        Text(address).textSelection(.enabled)
                    }
                }
                Section {
                    LabeledContent("Password") { Text(password).monospaced().textSelection(.enabled) }
                    Button("Copy Password", systemImage: "doc.on.doc") { PaperPassword.copy(password) }
                } footer: {
                    Text("Give it to the client by phone or text message, never by email. It stays the same for every message to this client.")
                }
                Section("Message") { TextField("Message", text: $text, axis: .vertical).lineLimit(8...30) }
                Section {
                    NumberedSteps(SecureMail.steps)
                    if let problem { ProblemText(problem) }
                    Button("Choose Proton Mail", systemImage: "square.and.arrow.up") { send() }
                } header: {
                    Text("In Proton Mail")
                } footer: {
                    Text(
                        paper == nil
                            ? "The message goes along, and the email address is copied."
                            : "The PDF goes along, and the message is copied, ready to paste.")
                }
            }
            .myInfo(model)
            .navigationTitle(paper == nil ? "Ask for Documents" : "Send Securely")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { prepare() }
            .sheet(item: $sharing) { mail in
                ShareSheet(items: mail.file.map { [$0.url] } ?? [text]) { went in
                    sharing = nil
                    if went { dismiss() }
                }
                .presentationDetents([.medium, .large])
                .onDisappear { mail.file?.remove() }
            }
        }
    }

    private func prepare() {
        guard text.isEmpty else { return }
        address = model.records.taxpayer(clientId)?.emails.first ?? ""
        password = model.secureMailPassword(of: clientId)
        text =
            paper.map { SecureMail.cover($0.name, clientId: clientId, in: model.records) }
            ?? SecureMail.request(clientId: clientId, in: model.records)
    }

    private func send() {
        problem = nil
        // Kept from here on, because the client is about to need it.
        guard model.save({ $0.setSecureMailPassword(password, clientId: clientId) }) else { return problem = "The password could not be saved." }
        guard let paper else {
            if !address.isEmpty { UIPasteboard.general.string = address }
            sharing = Outgoing(file: nil)
            return
        }
        guard let file = SharedPDF(paper.pdf, name: paper.name) else { return problem = "The PDF could not be prepared. Is this device full?" }
        UIPasteboard.general.string = text
        sharing = Outgoing(file: file)
    }
}

extension AppModel {
    /// The one that the client has, or a new one.
    func secureMailPassword(of clientId: String) -> String {
        records.taxpayer(clientId)?.secureMailPassword ?? PaperPassword(random: SystemCryptography().randomBytes(PaperPassword.randomBytes)).text
    }
}

extension PaperPassword {
    /// Gone from the clipboard after two minutes.
    @MainActor static func copy(_ password: String) {
        UIPasteboard.general.setItems([[UIPasteboard.typeAutomatic: password]], options: [.expirationDate: Date().addingTimeInterval(120)])
    }
}

/// The switch in Your Practice, and where to get the app.
struct ProtonMailSection: View {
    @Binding var isOn: Bool?

    var body: some View {
        Section {
            Toggle("I use Proton Mail with clients", isOn: Binding(get: { isOn == true }, set: { isOn = $0 ? true : nil }))
            SourceRow(source: SecureMail.app)
            SourceRow(source: SecureMail.guide)
        } header: {
            Text("Exchanging documents")
        } footer: {
            Text(
                "Optional. Adds Ask for Documents to every client, and Send Securely to every document. You send from your own Proton Mail, "
                    + "and clients need no account. List Proton as a provider in your security plan.")
        }
    }
}
