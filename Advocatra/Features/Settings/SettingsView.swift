// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import LocalAuthentication
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    let model: VaultFlowViewModel
    @State private var backup: BackupFile?
    @State private var exporting = false
    @State private var choosing = false
    @State private var working = false
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Practice") {
                    NavigationLink("Your Details") { PracticeForm(model: model) }
                    NavigationLink("Engagement Letter Text") { LetterTemplateForm(model: model) }
                    NavigationLink("Services and Fees") { ServicesView(model: model) }
                    NavigationLink("Client Sources") { ClientSourcesView(model: model) }
                    NavigationLink("Assistant") { AssistantSettingsView() }
                    NavigationLink("Export for Saldima") { LedgerExportView(model: model) }
                }
                RemindersSection(model: model)
                backups
                SecuritySection(model: model)
                Section {
                    LabeledContent("Version", value: Self.version)
                    Link("Source code", destination: URL(string: "https://github.com/johnarleyburns/advocatra-ios")!)
                } header: {
                    Text("About")
                } footer: {
                    Text("Advocatra never files anything or sends anything to the IRS, and is not affiliated with it.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { HelpButton(model: model, topic: .settings) } }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .fileExporter(
                isPresented: $exporting, document: backup, contentType: .data,
                defaultFilename: "Advocatra \(model.today).advocatra"
            ) { result in
                backup = nil
                switch result {
                case .success: model.backupWasSaved()
                case .failure: problem = "The backup was not saved."
                }
            }
        }
    }

    private var backups: some View {
        Section {
            if let plan = model.backupPlan {
                LabeledContent("Folder", value: plan.folder)
            }
            LabeledContent("Last backup", value: model.lastBackup.map(DayText.text) ?? "Never")
            if model.backupPlan == nil {
                Button("Back Up by Itself\u{2026}") { choosing = true }
            } else {
                Button { Task { await model.backUp(evenIfUnchanged: true) } } label: {
                    if model.isBackingUp { ProgressView() } else { Text("Back Up Now") }
                }
                .disabled(model.isBackingUp)
            }
            Button { Task { await makeBackup() } } label: {
                if working { ProgressView() } else { Text("Save a Copy Somewhere Else") }
            }
            .disabled(working)
            if model.backupPlan != nil {
                Button("Stop Backing Up", role: .destructive) { model.stopBackingUp() }
            }
            if let problem = problem ?? model.backupProblem { Text(problem).foregroundStyle(.red) }
        } header: {
            Text("Backup")
        } footer: {
            Text(
                model.backupPlan == nil
                    ? "Choose a folder that is not only on this device, such as one in iCloud Drive. Advocatra then backs up "
                        + "every client, matter, document, form and invoice there when something has changed."
                    : "One encrypted file with everything, made when you open or leave the app and something has changed. "
                        + "The last \(BackupKeeping.recent) stay, and the last one of each month for \(BackupKeeping.years) years. "
                        + "Your passphrase or recovery code opens them on a new device.")
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
            problem = nil
            guard case let .success(folder) = result else { return }
            Task { await model.backUpByItself(in: folder) }
        }
    }

    private func makeBackup() async {
        problem = nil
        working = true
        defer { working = false }
        guard let data = await model.makeBackup() else {
            problem = model.saveError
            model.saveError = nil
            return
        }
        backup = BackupFile(data: data)
        exporting = true
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] ?? "") (\(info?["CFBundleVersion"] ?? ""))"
    }
}

/// What protects the vault, and the stricter choice.
private struct SecuritySection: View {
    let model: VaultFlowViewModel

    private static let hasBiometry = LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)

    var body: some View {
        Section {
            Toggle(
                "Never Open with the Device Passcode",
                isOn: Binding(
                    get: { model.records.practice.biometryOnly == true }, set: { model.setBiometryOnly($0) }))
        } header: {
            Text("Security")
        } footer: {
            Text(
                "Everything is encrypted with Apple's CryptoKit (AES-256). The key is in this device's Keychain, behind Face ID "
                    + "or Touch ID. Someone who knows your device passcode could use that instead, unless this is on. Then "
                    + (Self.hasBiometry ? "only your face, finger or passphrase opens it." : "only your passphrase opens it."))
        }
    }
}

struct BackupFile: FileDocument {
    static let readableContentTypes: [UTType] = [.data, .commaSeparatedText]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct RestoreView: View {
    let model: VaultFlowViewModel
    @State private var choosing = false
    @State private var file: Data?
    @State private var fileName = ""
    @State private var secret = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button(file == nil ? "Choose the Backup File" : fileName) { choosing = true }
                }
                Section {
                    SecureField("Passphrase or recovery code", text: $secret)
                        .textContentType(.password)
                } footer: {
                    Text("The one that belonged to the vault when the backup was made.")
                }
                if let message = model.errorMessage { Text(message).foregroundStyle(.red) }
                Button {
                    Task {
                        if let file, await model.restore(file, secret: secret) { dismiss() }
                    }
                } label: {
                    if model.isLoading { ProgressView() } else { Text("Restore") }
                }
                .disabled(file == nil || secret.isEmpty || model.isLoading)
            }
            .navigationTitle("Restore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.data]) { result in
                guard case let .success(url) = result else { return }
                let mayRead = url.startAccessingSecurityScopedResource()
                defer { if mayRead { url.stopAccessingSecurityScopedResource() } }
                model.errorMessage = nil
                file = try? Data(contentsOf: url)
                fileName = url.lastPathComponent
                if file == nil { model.errorMessage = "That file could not be read." }
            }
        }
    }
}
