// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraStorage
import SwiftUI
import UniformTypeIdentifiers

/// Where backups go, and the code that locks them.
struct BackupView: View {
    let model: AppModel
    @State private var isChoosing = false
    @State private var copy: URL?
    @State private var isExporting = false
    @State private var isCopying = false
    @State private var isStopping = false
    @State private var shown: ShownCode?

    private struct ShownCode: Identifiable {
        let code: RecoveryCode
        let isConfirming: Bool
        var id: String { code.text }
    }

    var body: some View {
        Form {
            if model.savedKey == nil || model.needsCode { codeFirst }
            if let plan = model.backupPlan { running(plan) } else { setup }
            if let problem = model.backupProblem { Text(problem).foregroundStyle(.red) }
        }
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shown) { RecoveryCodeView(model: model, code: $0.code, isConfirming: $0.isConfirming) }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.folder]) { result in
            guard case let .success(folder) = result else { return }
            Task { await model.backUpByItself(in: folder) }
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

    /// A code that this device has not seen saved is never shown as if it were the one in use.
    private func showCode() {
        Task { shown = await model.recoveryCode().map { ShownCode(code: $0, isConfirming: model.needsCode || BackupKeys.name(of: $0) != model.savedKey) } }
    }

    private var codeFirst: some View {
        Section {
            Button("Get Your Recovery Code") { showCode() }
        } header: {
            Text("First")
        } footer: {
            Text(
                "Every backup is locked with it, so you need no password. "
                    + (model.backupPlan?.isLocked == false
                        ? "The older backups in \(model.backupPlan?.folder ?? "your folder") are not locked. Delete them once there is a new one."
                        : "You print it or save it once."))
        }
    }

    @ViewBuilder private var setup: some View {
        Section {
            Button("Choose a Folder") { isChoosing = true }
                .disabled(model.savedKey == nil || model.isBackingUp)
        } footer: {
            Text(
                "Choose one that is not only on this device, such as one in iCloud Drive. Advocatra saves a backup of everything "
                    + "there when you open or leave the app and something has changed.")
        }
        Section {
            copyButton("Save One Copy Now").disabled(model.savedKey == nil || isCopying)
        }
        if model.savedKey != nil { codeAgain }
    }

    private var codeAgain: some View {
        Section { Button("Show the Recovery Code") { showCode() } }
    }

    @ViewBuilder private func running(_ plan: BackupPlan) -> some View {
        Section {
            LabeledContent("Folder", value: plan.folder)
            LabeledContent("Last backup", value: model.lastBackup.map(DayText.text) ?? "Never")
            LabeledContent("Locked with", value: plan.key != nil ? "Your recovery code" : plan.isLocked ? "Your old password" : "Nothing yet")
        } footer: {
            Text(
                "One file with everything for each day with changes. The last \(BackupKeeping.recent) stay, and the last one of "
                    + "each month for \(BackupKeeping.years) years. To change the folder, turn backups off and on.")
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
                    Text("The backups you have stay where they are, and your recovery code still opens them.")
                }
        }
        if plan.key != nil { codeAgain }
    }

    private func copyButton(_ title: String) -> some View {
        Button {
            isCopying = true
            Task {
                defer { isCopying = false }
                guard let file = await model.makeBackup() else { return }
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
    @State private var typed = ""
    /// Only when iCloud Keychain does not have the code.
    @State private var asksForCode = false
    @Environment(\.dismiss) private var dismiss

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
                if asksForCode {
                    Section {
                        TextField("Recovery code", text: $typed, axis: .vertical)
                            .textInputAutocapitalization(.never).autocorrectionDisabled().font(.body.monospaced())
                    } footer: {
                        Text(
                            "This device does not have the code yet. Type the one you printed or saved. If iCloud Keychain is on, it can also arrive "
                                + "by itself after a few minutes. A backup from before December 29, 2026 may have a password of yours instead.")
                    }
                }
                if let message = model.errorMessage { Text(message).foregroundStyle(.red) }
                Button {
                    Task {
                        guard let file else { return }
                        switch await model.restore(file, typed: typed.trimmed) {
                        case .done: dismiss()
                        case .needsCode: asksForCode = true
                        case .failed: break
                        }
                    }
                } label: {
                    if model.isLoading { ProgressView() } else { Text("Restore") }
                }
                .disabled(file == nil || model.isLoading)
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
                (typed, asksForCode) = ("", false)
                file = try? Backup.copy(of: url)
                fileName = url.lastPathComponent
                if file == nil { model.errorMessage = "That file could not be read." }
            }
            .onDisappear { discardFile() }
            .interactiveDismissDisabled(model.isLoading)
        }
    }
}
