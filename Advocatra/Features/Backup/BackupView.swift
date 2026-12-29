// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraStorage
import SwiftUI
import UniformTypeIdentifiers

/// Where backups go, and whether they are locked. The same as in Saldima.
struct BackupView: View {
    let model: AppModel
    /// Off unless the person asks for one: a lost password loses every backup (owner, 2026-12-28).
    @State private var usesPassword = false
    @State private var password = ""
    @State private var again = ""
    @State private var isChoosing = false
    @State private var copy: URL?
    @State private var isExporting = false
    @State private var isCopying = false
    @State private var isStopping = false

    private var passwordProblem: String? { usesPassword ? BackupPassword.problem(password, again: again) : nil }

    var body: some View {
        Form {
            if let plan = model.backupPlan { running(plan) } else { setup }
            if let problem = model.backupProblem { Text(problem).foregroundStyle(.red) }
        }
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.folder]) { result in
            guard case let .success(folder) = result else { return }
            let secret = usesPassword ? password : nil
            Task {
                await model.backUpByItself(in: folder, password: secret)
                if model.backupPlan != nil { (password, again) = ("", "") }
            }
        }
        .fileMover(isPresented: $isExporting, file: copy) { result in
            if case .success = result { model.backupWasSaved() }
            discardCopy()
        } onCancellation: {
            discardCopy()
        }
    }

    private func discardCopy() {
        if let copy { Backup.discard(copy) }
        copy = nil
    }

    @ViewBuilder private var setup: some View {
        Section {
            Toggle("Lock with a Password", isOn: $usesPassword)
            if usesPassword {
                SecureField("Password", text: $password).textContentType(.newPassword)
                SecureField("Password again", text: $again).textContentType(.newPassword)
                if !again.isEmpty, let passwordProblem {
                    Text(passwordProblem).font(.callout).foregroundStyle(.secondary)
                }
            }
        } footer: {
            Text(
                usesPassword
                    ? "Nobody can open a locked backup without the password, and nobody can recover it. If you lose it, your backups are lost."
                    : "There is no password to lose. But anyone who gets the file can read every client's records, Social Security numbers "
                        + "and documents, so choose a place that only you can open.")
        }
        Section {
            Button("Choose a Folder") { isChoosing = true }
                .disabled(passwordProblem != nil || model.isBackingUp)
        } footer: {
            Text(
                "Choose one that is not only on this device, such as one in iCloud Drive. Advocatra saves a backup of everything "
                    + "there when you open or leave the app and something has changed.")
        }
        Section {
            copyButton("Save One Copy Now").disabled(passwordProblem != nil || isCopying)
        }
    }

    @ViewBuilder private func running(_ plan: BackupPlan) -> some View {
        Section {
            LabeledContent("Folder", value: plan.folder)
            LabeledContent("Last backup", value: model.lastBackup.map(DayText.text) ?? "Never")
            LabeledContent("Locked", value: plan.isLocked ? "With your password" : "No")
        } footer: {
            Text(
                "One file with everything for each day with changes. The last \(BackupKeeping.recent) stay, and the last one of "
                    + "each month for \(BackupKeeping.years) years. To change the password or the folder, turn backups off and on.")
        }
        Section {
            Button { Task { await model.backUp(evenIfUnchanged: true) } } label: {
                if model.isBackingUp { ProgressView() } else { Text("Back Up Now") }
            }
            .disabled(model.isBackingUp)
            copyButton("Save a Copy Somewhere Else").disabled(isCopying)
            Button("Turn Backups Off", role: .destructive) { isStopping = true }
                .confirmationDialog("Turn backups off?", isPresented: $isStopping, titleVisibility: .visible) {
                    Button("Turn Off", role: .destructive) { model.stopBackingUp() }
                } message: {
                    Text("The backups you have stay where they are.")
                }
        }
    }

    private func copyButton(_ title: String) -> some View {
        Button {
            let secret = usesPassword ? password : nil
            isCopying = true
            Task {
                defer { isCopying = false }
                guard let file = await model.makeBackup(password: secret) else { return }
                discardCopy()
                copy = file
                isExporting = true
            }
        } label: {
            if isCopying { ProgressView() } else { Text(title) }
        }
    }
}

/// Something short to save, such as the payments file.
struct SavedFile: FileDocument {
    static let readableContentTypes: [UTType] = [.commaSeparatedText]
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
    let model: AppModel
    @State private var choosing = false
    /// A copy of our own.
    @State private var file: URL?
    @State private var fileName = ""
    @State private var secret = ""
    @Environment(\.dismiss) private var dismiss

    private var isLocked: Bool { file.map(Backup.isLocked) ?? false }

    private func discardFile() {
        if let file { Backup.discard(file) }
        file = nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button(file == nil ? "Choose the Backup File" : fileName) { choosing = true }
                }
                if isLocked {
                    Section {
                        SecureField("Password", text: $secret).textContentType(.password)
                    } footer: {
                        Text("The one you chose for your backups. Advocatra cannot recover it.")
                    }
                }
                if let message = model.errorMessage { Text(message).foregroundStyle(.red) }
                Button {
                    Task {
                        if let file, await model.restore(file, password: isLocked ? secret : nil) { dismiss() }
                    }
                } label: {
                    if model.isLoading { ProgressView() } else { Text("Restore") }
                }
                .disabled(file == nil || (isLocked && secret.isEmpty) || model.isLoading)
            }
            .navigationTitle("Restore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(model.isLoading) } }
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.data]) { result in
                guard case let .success(url) = result else { return }
                let mayRead = url.startAccessingSecurityScopedResource()
                defer { if mayRead { url.stopAccessingSecurityScopedResource() } }
                model.errorMessage = nil
                discardFile()
                file = try? Backup.copy(of: url)
                fileName = url.lastPathComponent
                if file == nil { model.errorMessage = "That file could not be read." }
            }
            .onDisappear { discardFile() }
            .interactiveDismissDisabled(model.isLoading)
        }
    }
}
