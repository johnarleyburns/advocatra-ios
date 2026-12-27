// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    let model: VaultFlowViewModel
    @State private var backup: BackupFile?
    @State private var exporting = false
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
                    NavigationLink("Export for Saldima") { LedgerExportView(model: model) }
                }
                RemindersSection(model: model)
                Section {
                    Button {
                        Task { await makeBackup() }
                    } label: {
                        if working { ProgressView() } else { Text("Save a Backup") }
                    }
                    .disabled(working)
                    LabeledContent("Last backup", value: model.lastBackup.map(DayText.text) ?? "Never")
                    if let problem { Text(problem).foregroundStyle(.red) }
                } header: {
                    Text("Backup")
                } footer: {
                    Text(
                        "One encrypted file with every client, matter and document. Keep it off this phone, such as "
                            + "in iCloud Drive. Your passphrase or recovery code opens it on a new phone.")
                }
                Section {
                    LabeledContent("Version", value: Self.version)
                    Link("Source code", destination: URL(string: "https://github.com/johnarleyburns/advocatra-ios")!)
                } header: {
                    Text("About")
                } footer: {
                    Text("Advocatra never files or sends anything. It is not affiliated with the IRS.")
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
