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
    /// Chosen, and shared with other people.
    @State private var sharedFolder: URL?
    @State private var isAskingAboutFirm = false
    @State private var hasOpenRecords = false
    @State private var shown: ShownCode?

    private struct ShownCode: Identifiable {
        let code: RecoveryCode
        let isConfirming: Bool
        var id: String { code.text }
    }

    var body: some View {
        Form {
            if model.needsCode { codeFirst }
            if let plan = model.backupPlan { running(plan) } else { setup }
            if let problem = model.backupProblem { ProblemText(problem) }
        }
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shown) { RecoveryCodeView(model: model, code: $0.code, isConfirming: $0.isConfirming) }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.folder]) { result in
            guard case let .success(folder) = result else { return }
            guard !isShared(folder) else { return sharedFolder = folder }
            Task { await model.backUpByItself(in: folder) }
        }
        .confirmationDialog(
            "This folder is shared", isPresented: Binding(get: { sharedFolder != nil }, set: { if !$0 { sharedFolder = nil } }), titleVisibility: .visible,
            presenting: sharedFolder
        ) { folder in
            Button("It Is for My Firm") { Task { await model.backUpByItself(in: folder, forFirm: true) } }
            Button("Only a Locked Backup") { Task { await model.backUpByItself(in: folder) } }
        } message: { _ in
            Text(Self.aboutFirm)
        }
        .confirmationDialog("Client folders for your firm?", isPresented: $isAskingAboutFirm, titleVisibility: .visible) {
            Button("Share Them with My Firm") { Task { await model.shareWithFirm(true) } }
        } message: {
            Text(Self.aboutFirm)
        }
        .task(id: model.backupPlan?.mark) {
            guard let mark = model.backupPlan?.mark, model.isFolderShared else { return hasOpenRecords = false }
            hasOpenRecords = await Task.detached { Backup.hasOpenRecords(in: mark) }.value
        }
        .fileMover(isPresented: $isExporting, file: copy) { result in
            if case .success = result { model.backupWasSaved() }
            discardCopy()
        } onCancellation: {
            discardCopy()
        }
    }

    private static let aboutFirm =
        "For your firm, Advocatra puts a readable folder for every client there. Everyone who can open the folder can read them, and the papers can have "
        + "tax numbers on them. Your full backup goes beside them, locked, and only your recovery code opens it."

    private func isShared(_ folder: URL) -> Bool {
        let isScoped = folder.startAccessingSecurityScopedResource()
        defer { if isScoped { folder.stopAccessingSecurityScopedResource() } }
        return BackupFolder.isShared(folder)
    }

    private var firm: some View {
        Section {
            Toggle(
                "Client Folders for My Firm",
                isOn: Binding(
                    get: { model.backupPlan?.sharesWithFirm == true },
                    set: { on in if on { isAskingAboutFirm = true } else { Task { await model.shareWithFirm(false) } } })
            )
            .disabled(model.isBackingUp || model.needsCode)
            if hasOpenRecords {
                ProblemText(
                    "There are open backups in this folder from before. They hold everything: full tax numbers, private notes and your signature. Once a "
                        + "locked backup is made, delete \(ClientFolders.folder) and files ending in .zip there, or move them to a folder of your own.")
            }
        } header: {
            Text("Shared folder")
        } footer: {
            // 26 CFR 301.7216-2(c)(2).
            SourceText(
                "They are in \(ClientFolders.firmFolder), without private papers, private notes, fees, tasks and study clients. What you mark as private later is taken out "
                    + "with the next backup. Changes that others make do not come back into Advocatra, so share the folder as View Only. It is only for people "
                    + "of your own firm in the United States who work for these clients (26 CFR 301.7216-2). For anyone else, such as an attorney outside your "
                    + "firm, make a binder. If you turn this off, or somebody leaves, stop sharing in the Files app.")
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

    /// Only where there is a choice.
    private var lock: some View {
        Section {
            Toggle(
                "Lock with a Recovery Code",
                isOn: Binding(
                    get: { model.backupPlan?.isLocked ?? false },
                    set: { wanted in
                        Task {
                            if !wanted { await model.stopLocking() } else if await !model.startLocking() { showCode() }
                        }
                    })
            )
            .disabled(model.isBackingUp)
        } footer: {
            Text(
                "iCloud Drive encrypts your backups, so they need no code there. With a code, not even Apple can open them, unless you already use "
                    + "Advanced Data Protection.")
        }
    }

    private var codeFirst: some View {
        Section {
            Button("Get Your Recovery Code") { showCode() }
        } header: {
            Text("First")
        } footer: {
            Text("This folder is \(model.isFolderShared ? "shared" : "not in iCloud Drive"), so its backups are locked. You print or save the code once, and need no password.")
        }
    }

    @ViewBuilder private var setup: some View {
        Section {
            Button("Choose a Folder") { isChoosing = true }
                .disabled(model.isBackingUp)
        } footer: {
            Text(
                "Choose one that is not only on this device, such as one in iCloud Drive. Advocatra saves a backup of everything "
                    + "there when you open or leave the app and something has changed. In iCloud Drive you need no password. Anywhere else a recovery "
                    + "code locks the backups. A folder that you share with your firm works too: they get readable client folders, and the backup is locked.")
        }
        Section {
            copyButton("Save One Copy Now").disabled(isCopying)
        } footer: {
            Text("A single copy can go anywhere, so it is always locked with your recovery code.")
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
            LabeledContent(
                "Encrypted by",
                value: plan.key != nil ? "Your recovery code" : plan.isLocked ? "Your old password" : model.isFolderInICloud ? "iCloud" : "Nothing yet")
        } footer: {
            Text(
                (plan.isLocked
                    ? "One file with everything for each day with changes. "
                    : "Open \(ClientFolders.folder) in the Files app or on a computer: a folder for each client, with ordinary PDFs. You can read them "
                        + "without Advocatra. Every document is stored once, and each day with changes adds a small file. ")
                    + "The last \(BackupKeeping.recent) days stay, and the last one of "
                    + "each month for \(BackupKeeping.years) years. To change the folder, turn backups off and on. Files from before you changed the lock stay until you delete them.")
        }
        Section {
            Button { Task { await model.backUp(evenIfUnchanged: true) } } label: {
                if model.isBackingUp { ProgressView() } else { Text("Back Up Now") }
            }
            .disabled(model.isBackingUp || (model.needsCode && !plan.isLocked))
            copyButton("Save a Copy Somewhere Else").disabled(isCopying)
            Button("Turn Backups Off", role: .destructive) { isStopping = true }
                .confirmationDialog("Turn backups off?", isPresented: $isStopping, titleVisibility: .visible) {
                    Button("Turn Off", role: .destructive) { model.stopBackingUp() }
                } message: {
                    Text("The backups you have stay where they are. Your recovery code still opens the locked ones.")
                }
        }
        if model.isFolderShared || plan.sharesWithFirm == true { firm }
        if model.isFolderInICloud, !plan.isLocked {
            Section {
                Text(
                    "Do not share this folder: \(ClientFolders.recordsFolder) in it holds everything, also what is private. These files are also on every Mac and PC where you use "
                        + "iCloud Drive. Turn on Advanced Data Protection for your Apple Account. Without it Apple keeps a key to iCloud Drive. With it only your devices can open these "
                        + "folders. Set up a recovery contact or key first: Apple cannot let you back in.")
                SourceRow(source: LawSource(label: "Advanced Data Protection", title: "How to turn it on", url: "https://support.apple.com/en-us/108756"))
            } header: {
                Text("Only you")
            }
        }
        if model.isFolderInICloud, !model.needsCode { lock }
        if model.savedKey != nil { codeAgain }
    }

    private func copyButton(_ title: String) -> some View {
        Button {
            // Nothing is locked with a code that nobody has saved.
            guard model.savedKey != nil else { return showCode() }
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
    @State private var choosingFolder = false
    /// The way back into a folder that was picked.
    @State private var folder: Data?
    @State private var folderName = ""
    @State private var days: [String] = []
    @State private var day = ""
    /// Only when iCloud Keychain does not have the code.
    @State private var asksForCode = false
    @Environment(\.dismiss) private var dismiss

    private func choose(_ url: URL) {
        model.errorMessage = nil
        discardFile()
        (typed, asksForCode) = ("", false)
        (folder, days) = (nil, [])
        guard let place = try? BackupFolder.remember(url), let found = try? Backup.days(in: place.mark), let newest = found.first else {
            return model.errorMessage = "There is no Advocatra backup in that folder."
        }
        (folder, folderName, days, day) = (place.mark, place.name, found, newest)
    }

    private func discardFile() {
        if let file { Backup.discard(file) }
        file = nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button(folder == nil ? "Choose the Backup Folder" : folderName) { choosingFolder = true }
                    if !days.isEmpty {
                        Picker("Backup of", selection: $day) { ForEach(days, id: \.self) { Text(DayText.text($0)).tag($0) } }
                    }
                } footer: {
                    Text("For backups in iCloud Drive. Choose the folder you chose for backups, or \(ClientFolders.folder) in it.")
                }
                Section {
                    Button(file == nil ? "Choose a Backup File" : fileName) { choosing = true }
                } footer: {
                    Text("For one file, such as a locked backup. Its name ends in .age or .zip.")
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
                if let message = model.errorMessage { ProblemText(message) }
                Button {
                    Task {
                        if let folder {
                            if await model.restore(folder: folder, day: day) { dismiss() }
                            return
                        }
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
                .disabled((file == nil && folder == nil) || model.isLoading)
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
                (folder, days) = (nil, [])
                file = try? Backup.copy(of: url)
                fileName = url.lastPathComponent
                if file == nil { model.errorMessage = "That file could not be read." }
            }
            // Two importers on one view cancel each other, so this one has a place of its own.
            .background {
                Color.clear.fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
                    guard case let .success(url) = result else { return }
                    choose(url)
                }
            }
            .onDisappear { discardFile() }
            .interactiveDismissDisabled(model.isLoading)
        }
    }
}
