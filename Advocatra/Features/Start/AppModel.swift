// SPDX-License-Identifier: AGPL-3.0-only
//
// The records on this device are the only ones there are, apart from backups:
// nothing here makes a network call, and no server of ours exists (docs/PLAN.md).
//
// Real Face ID and filesystem calls mean this is checked by the owner on his
// phone. Decisions that matter belong in AdvocatraCore or AdvocatraStorage,
// where they are tested.
import AdvocatraCore
import AdvocatraForms
import AdvocatraStorage
import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class AppModel {
    enum Stage: Equatable {
        case loading
        /// Nothing has been saved on this device yet.
        case welcome
        case noPasscode
        case locked
        /// There are records, but they cannot be read.
        case damaged
        case open
    }

    /// Long enough to look something up in another app without losing a
    /// half-filled form, short enough for a phone left on a desk.
    static let lockAfterSeconds: TimeInterval = 120

    private(set) var stage: Stage = .loading
    var errorMessage: String?
    var saveError: String?
    private(set) var isLoading = false

    /// In memory only while the app is unlocked.
    private(set) var records: PracticeRecords = .empty

    /// Once, however often SwiftUI makes a model.
    private static let cleanedUp: Void = { Backup.cleanUp(); SharedPDF.cleanUp(); cleanInbox() }()
    private let store: PracticeStore
    private var leftAt: Date?

    /// What iOS put there for us and a crash left behind. Something from today can be on its way to `receive`.
    private static func cleanInbox() {
        let inbox = URL.documentsDirectory.appendingPathComponent("Inbox", isDirectory: true)
        let files = (try? FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: [.addedToDirectoryDateKey])) ?? []
        for file in files {
            let added = (try? file.resourceValues(forKeys: [.addedToDirectoryDateKey]))?.addedToDirectoryDate ?? .distantPast
            if Date().timeIntervalSince(added) > 86_400 { try? FileManager.default.removeItem(at: file) }
        }
    }

    private let isInICloud: @Sendable (Data) -> Bool?

    init(store: PracticeStore = .default, isInICloud: @escaping @Sendable (Data) -> Bool? = { BackupFolder.isInICloud($0) }) {
        self.store = store
        self.isInICloud = isInICloud
        _ = Self.cleanedUp
    }

    // MARK: Opening

    func open() async {
        guard stage != .open, !isLoading else { return }
        guard DeviceLock.hasPasscode else { return stage = .noPasscode }
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil
        do {
            guard let found = try store.load() else { return stage = .welcome }
            if found.practice.appLockOff != true {
                stage = .locked
                guard await DeviceLock.ask("Open your client files") else { return }
            }
            show(found)
        } catch {
            // Never carry on with empty records here: the next save would replace the real ones.
            let isDamaged = (try? store.isDamaged()) ?? false
            errorMessage = isDamaged ? nil : "The records on this device could not be read. Nothing was changed. Please try again."
            stage = isDamaged ? .damaged : .locked
        }
    }

    func start() {
        do {
            try store.save(.empty)
            show(.empty)
        } catch {
            errorMessage = "Nothing could be saved on this device. Is it full?"
        }
    }

    private func show(_ found: PracticeRecords) {
        records = found
        errorMessage = nil
        lastBackup = store.lastBackup()
        backupPlan = store.loadBackupPlan()
        savedKey = store.savedKey()
        isBackedUp = backupPlan?.contents != nil && backupPlan?.contents == store.digest()
        stage = .open
        scheduleReminders()
        Task { await backUp() }
        // Restored records can want reminders on a device that has not been asked yet.
        if records.practice.remindersOn == true { Task { await allowReminders() } }
    }

    /// Asks once, then schedules again: iOS refuses reminders added before it was allowed to show them.
    @discardableResult
    func allowReminders() async -> Bool {
        let allowed = await Reminders.ask()
        if allowed, stage == .open { scheduleReminders() }
        return allowed
    }

    // MARK: Locking

    var hasAppLock: Bool { records.practice.appLockOff != true }

    func lock() {
        guard stage == .open, hasAppLock else { return }
        records = .empty
        stage = .locked
    }

    /// Turning it off asks once more, so that nobody else does it on an open phone.
    func setAppLock(_ on: Bool) async {
        if !on {
            guard await DeviceLock.ask("Turn off the lock of Advocatra") else { return }
        }
        guard stage == .open else { return }
        save { $0.practice.appLockOff = on ? nil : true }
    }

    func leftTheScreen() {
        leftAt = Date()
        guard backupPlan != nil, !isBackedUp else { return }
        // iOS then gives the backup some seconds more.
        let pause = UIApplication.shared.beginBackgroundTask()
        Task {
            await backUp()
            UIApplication.shared.endBackgroundTask(pause)
        }
    }

    private func scheduleReminders() {
        Reminders.schedule(records, lastBackup: lastBackup, isBackedUp: isBackedUp, today: today)
    }

    /// At once, before the shield goes, so that what was open does not flash up. False if the app was not really away.
    func lockIfLongAway() -> Bool {
        guard let leftAt else { return false }
        self.leftAt = nil
        if Date().timeIntervalSince(leftAt) > Self.lockAfterSeconds { lock() }
        return true
    }

    #if DEBUG
    /// Fills a throwaway folder with the demo practice. A simulator has no passcode, so nothing is asked.
    func openDemo() throws {
        try store.setLastBackup(DemoPractice.today)
        var demo = try DemoPractice.records()
        if Demo.screen == .education || Demo.screen == .course { demo.education = DemoPractice.education }
        if Demo.screen == .yourPractice { demo.practice.signature = DemoPractice.scribble([1, 0.4, 0.5, 0.4, 0.9]).forKeeping }
        if Demo.screen == .study { try DemoPractice.addStudyClient(to: &demo) }
        try store.save(demo)
        show(demo)
        try Demo.addPapers(to: self)
        try Demo.addForm(to: self)
        Demo.addCertificate(to: self)
        Demo.addPolicies(to: self)
    }
    #endif

    // MARK: Changing

    /// The only way a screen changes the records. The change is on disk before
    /// it shows; if it cannot be saved, nothing changes and the person is told.
    @discardableResult
    func save(_ change: (inout PracticeRecords) throws -> Void) -> Bool {
        guard stage == .open else {
            saveError = "Advocatra is locked."
            return false
        }
        do {
            var updated = records
            try change(&updated)
            guard updated != records else { return true }
            try store.save(updated)
            // A deleted document is erased, but only once no record on disk needs it.
            for ref in updated.documentRefsMissing(since: records) { store.deleteDocument(ref) }
            records = updated
            isBackedUp = false
            scheduleReminders()
            return true
        } catch let error as CaseValidationError {
            saveError = error.description
        } catch {
            saveError = "The change could not be saved. Nothing was changed."
        }
        return false
    }

    // MARK: Documents

    /// Files a PDF.
    @discardableResult
    func addDocument(
        pdf: Data, title: String, type: CaseDocumentType, clientId: String, matterId: String?, taxYear: Int?,
        isPrivate: Bool = false, awaitingSignature: Bool = false
    ) -> Bool {
        file([pdf]) { records, refs in
            records.save(
                CaseDocument(
                    id: newId(), taxpayerId: clientId, matterId: matterId, type: type, taxYear: taxYear,
                    description: title, fileRef: refs[0], uploadedAt: timestamp, isPrivate: isPrivate ? true : nil,
                    awaitingSignatureSince: awaitingSignature ? today : nil))
        }
    }

    /// The signed copy of a paper that was emailed.
    func fileSigned(_ pdf: Data, for sentId: String) -> Bool {
        file([pdf]) { records, refs in
            try records.fileSigned(sentId, id: newId(), fileRef: refs[0], day: today, timestamp: timestamp)
        }
    }

    /// A call, email or note, with the papers that came with it. All of it is saved, or nothing.
    func save(_ contact: Correspondence, clientId: String, attaching papers: [IncomingDocument]) -> Bool {
        file(papers.map(\.pdf)) { records, refs in
            var contact = contact
            for (paper, ref) in zip(papers, refs) {
                let document = CaseDocument(
                    id: newId(), taxpayerId: clientId, matterId: contact.matterId, type: .correspondence,
                    description: paper.name.trimmed.nilIfEmpty ?? contact.title, fileRef: ref, uploadedAt: timestamp,
                    isPrivate: contact.isPrivate)
                records.save(document)
                contact.relatedDocumentIds.append(document.id)
            }
            records.save(contact)
        }
    }

    /// With a certificate, that PDF takes the place of the one it had.
    func save(_ course: CECourse, certificate: Data?) -> Bool {
        guard let certificate else { return save { $0.education?.save(course) } }
        return file([certificate]) { records, refs in
            var course = course
            course.certificate = refs[0]
            records.education?.save(course)
        }
    }

    /// Adopts a policy: from today on, this PDF is what the firm follows. Earlier ones stay on file.
    func adopt(_ kind: PolicyKind, pdf: Data, title: String, missing: [String]) -> Bool {
        file([pdf]) { records, refs in
            records.adopt(
                FirmPolicy(
                    id: newId(), kind: kind, title: title, fileRef: refs[0], adoptedOn: today, missing: missing.isEmpty ? nil : missing))
        }
    }

    /// Puts the PDFs on disk, then the change that points to them.
    private func file(_ pdfs: [Data], _ change: (inout PracticeRecords, [String]) throws -> Void) -> Bool {
        guard stage == .open else {
            saveError = "Advocatra is locked."
            return false
        }
        var refs: [String] = []
        var saved = false
        do {
            for pdf in pdfs { refs.append(try store.saveDocument(pdf)) }
            saved = save { try change(&$0, refs) }
        } catch {
            saveError = "The document could not be saved."
        }
        // The same PDF may be filed somewhere else already.
        if !saved { for ref in refs where !records.fileRefs.contains(ref) { store.deleteDocument(ref) } }
        return saved
    }

    func pdf(of document: CaseDocument) -> Data? { pdf(ref: document.fileRef) }

    func pdf(ref: String) -> Data? {
        guard stage == .open else { return nil }
        return try? store.loadDocument(ref)
    }

    /// Everything about a client in one PDF. It can be hundreds of pages, so it is made away from the screen.
    func makeBinder(clientId: String, options: BinderOptions) async -> BinderRenderer.Result? {
        guard stage == .open else { return nil }
        let (store, records, day) = (store, records, today)
        return await Task.detached {
            BinderRenderer.make(clientId: clientId, options: options, records: records, day: day, calendar: .current) {
                try? store.loadDocument($0.fileRef)
            }
        }.value
    }

    // MARK: From other apps

    /// A PDF or picture sent here with Open in Advocatra, such as an email printed to PDF. It waits in memory until a
    /// client is chosen.
    var arrived: IncomingDocument?

    func receive(_ url: URL) {
        let mayRead = url.startAccessingSecurityScopedResource()
        defer { if mayRead { url.stopAccessingSecurityScopedResource() } }
        guard url.isFileURL else { return }
        let pdf = (try? Data(contentsOf: url)).flatMap { PDFMaker.pdf(from: $0) }
        // iOS puts a copy into Documents/Inbox, which is not protected the way the records are.
        if url.deletingLastPathComponent().lastPathComponent == "Inbox" { try? FileManager.default.removeItem(at: url) }
        if let pdf {
            arrived = IncomingDocument(pdf: pdf, name: url.deletingPathExtension().lastPathComponent)
        } else {
            saveError = AddPDFMenu.problem
        }
    }

    // MARK: Backups

    private(set) var lastBackup: String?

    var backupReminder: String? {
        backupProblem
            ?? BackupReminder.text(
                lastBackup: lastBackup, today: today, clientCount: records.taxpayers.count, isCurrent: isBackedUp)
    }

    /// Nil while backups are only made by hand.
    private(set) var backupPlan: BackupPlan? {
        didSet {
            isFolderInICloud = backupPlan.map { isInICloud($0.mark) ?? true } ?? false
            isFolderShared = backupPlan.map { BackupFolder.isShared($0.mark) ?? ($0.sharesWithFirm == true) } ?? false
        }
    }
    /// Other people can open it, so the backup is locked. His firm can have readable client folders beside it.
    private(set) var isFolderShared = false
    /// Where it is not, every backup is locked. A folder that cannot be reached now is asked again when a backup is made.
    private(set) var isFolderInICloud = false
    private(set) var backupProblem: String?
    private(set) var isBackingUp = false
    /// Nothing changed since the last backup in the folder.
    private var isBackedUp = false

    /// The code that locks the backups, once the person has shown to have saved it.
    private(set) var savedKey: String?
    /// The folder has to be locked and no code does it yet. One with a password from before there were codes goes on until then.
    var needsCode: Bool { backupPlan.map { $0.key == nil && ($0.isLocked || !isFolderInICloud) } ?? false }

    /// The same code on every device of the person. A new one is kept at once, so that what was printed stays right.
    func recoveryCode() async -> RecoveryCode? {
        guard stage == .open, await DeviceLock.ask("Show your recovery code") else { return nil }
        if let code = savedKey.flatMap(BackupKeys.load) { return code }
        if let code = BackupKeys.all().first { return code }
        let code = BackupKeys.make()
        do {
            try BackupKeys.store(code)
        } catch {
            backupProblem = "This device could not keep the recovery code. Is there room, and a passcode?"
            return nil
        }
        return code
    }

    /// The person has it on paper or somewhere else. Backups that were waiting for it go on.
    func codeWasSaved(_ code: RecoveryCode) async -> Bool {
        let name = BackupKeys.name(of: code)
        do {
            try store.setSavedKey(name)
            savedKey = name
            if let plan = backupPlan, plan.key != name {
                let locked = plan.locked(with: name)
                try store.saveBackupPlan(locked)
                backupPlan = locked
                DeviceSecret.backupPassword.forget()
            }
        } catch {
            backupProblem = "That could not be saved on this device."
            return false
        }
        backupProblem = nil
        await backUp(evenIfUnchanged: true)
        return true
    }

    /// True if the code was saved before. Otherwise the person has to save it first, and nothing changes until then.
    func startLocking() async -> Bool {
        guard let code = savedKey.flatMap(BackupKeys.load) else { return false }
        return await codeWasSaved(code)
    }

    /// From the next backup on. Those that exist stay as they are.
    func stopLocking() async {
        guard let plan = backupPlan, plan.isLocked, isFolderInICloud, await DeviceLock.ask("Turn off the lock of your backups") else { return }
        do {
            let open = plan.locked(with: nil)
            try store.saveBackupPlan(open)
            backupPlan = open
        } catch {
            return backupProblem = "That could not be saved on this device."
        }
        backupProblem = nil
        await backUp(evenIfUnchanged: true)
    }

    /// Begins with the first backup, so that a folder that does not work is noticed now. In iCloud Drive no code is needed. Anywhere else
    /// nothing is written before there is one.
    func backUpByItself(in folder: URL, forFirm: Bool = false) async {
        backupProblem = nil
        do {
            let (mark, name) = try BackupFolder.remember(folder)
            var plan = BackupPlan(mark: mark, folder: name, key: isInICloud(mark) == true ? nil : savedKey)
            if forFirm { plan.sharesWithFirm = true }
            try store.saveBackupPlan(plan)
            backupPlan = plan
        } catch {
            return backupProblem = "That folder cannot be used. Please choose another one."
        }
        await backUp(evenIfUnchanged: true)
    }

    /// Turned off, the client folders stay as they are and get no news.
    func shareWithFirm(_ on: Bool) async {
        guard var plan = backupPlan else { return }
        plan.sharesWithFirm = on ? true : nil
        do {
            try store.saveBackupPlan(plan)
            backupPlan = plan
        } catch {
            return backupProblem = "That could not be saved on this device."
        }
        if on { await backUp(evenIfUnchanged: true) }
    }

    /// The files stay where they are, and so does the code that opens them.
    func stopBackingUp() {
        try? store.saveBackupPlan(nil)
        backupPlan = nil
        backupProblem = nil
        isBackedUp = false
    }

    /// What locks the next backup. Nil also says why.
    private func backupSecret() -> String? {
        if needsCode, backupPlan?.isLocked == true, let old = DeviceSecret.backupPassword.load() {
            return String(decoding: old, as: UTF8.self)
        }
        if let code = savedKey.flatMap(BackupKeys.load) {
            return code.text
        }
        // While the device is locked nothing can be read. It is tried again when the app comes back.
        if UIApplication.shared.isProtectedDataAvailable {
            // Gone from the Keychain, or never saved: the page then asks for one again.
            savedKey = nil
            backupProblem = "Backups are waiting for your recovery code. Open Settings, then Backup."
        }
        return nil
    }

    /// When the app is opened and when it is left, if there is something new.
    func backUp(evenIfUnchanged: Bool = false) async {
        guard stage == .open, let plan = backupPlan, !isBackingUp, evenIfUnchanged || !isBackedUp else { return }
        let password = plan.isLocked ? backupSecret() : nil
        guard !plan.isLocked || password != nil else { return }
        isBackingUp = true
        defer { isBackingUp = false }
        let (store, day, isInICloud) = (store, today, isInICloud)
        do {
            let done = try await Task.detached(priority: .utility) {
                try Backup.run(plan, from: store, password: password, today: day, isInICloud: isInICloud)
            }.value
            // Turned off, or moved to another folder, in the meantime.
            guard backupPlan?.mark == plan.mark, backupPlan?.key == plan.key, backupPlan?.sharesWithFirm == plan.sharesWithFirm else { return }
            try store.saveBackupPlan(done)
            backupPlan = done
            backupProblem = nil
            isBackedUp = done.contents == store.digest()
            backupWasSaved()
            if stage == .open { scheduleReminders() }
        } catch Backup.Problem.needsCode {
            // It can have been moved since it was chosen.
            isFolderInICloud = false
            isFolderShared = BackupFolder.isShared(plan.mark) ?? false
            backupProblem = "\(plan.folder) is \(isFolderShared ? "shared with other people" : "not in iCloud Drive"), so its backups have to be locked. "
                + "Open Settings, then Backup, and get your recovery code."
        } catch Backup.Problem.firmPlace {
            backupProblem = "\(plan.folder) is not in iCloud Drive any more, so nothing was written there. Open Settings, then Backup."
        } catch BackupArchive.Problem.tooLarge {
            backupProblem = "No backup was made: there are more than 4 GB of documents, which is more than one backup can hold."
        } catch is DocumentProblem {
            backupProblem = Self.lostDocument
        } catch {
            backupProblem = "The backup could not be saved in \(plan.folder)"
        }
    }

    /// One file to put anywhere, for the caller to move or discard. It can end up in an email, so it is always locked.
    func makeBackup() async -> URL? {
        guard stage == .open else { return nil }
        backupProblem = nil
        guard let secret = backupSecret() else { return nil }
        let (store, day) = (store, today)
        let file = await Task.detached { try? Backup.make(from: store, password: secret, today: day) }.value
        if file == nil {
            backupProblem = "The backup was not made, because a record or document could not be read."
        }
        return file
    }

    private static let lostDocument =
        "No backup was made, because the file of a document or certificate is missing or damaged. Look for one that does not open, and "
        + "delete it or add it again."

    func backupWasSaved() {
        try? store.setLastBackup(today)
        lastBackup = store.lastBackup()
    }

    enum RestoreResult { case done, needsCode, failed }

    /// Tries the codes in iCloud Keychain first, so that most people never type one.
    func restore(_ file: URL, typed: String) async -> RestoreResult {
        guard stage == .welcome || stage == .damaged else { return .failed }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        // Somebody's files are here already, even if they do not open.
        if stage == .damaged { guard await DeviceLock.ask("Restore your client files") else { return .failed } }
        let store = store
        let code = RecoveryCode(typed: typed)
        // A password of one's own, from before there were codes, is tried as it was typed.
        let passwords = (code.map { [$0.text] } ?? []) + BackupKeys.all().map(\.text) + (typed.isEmpty ? [] : [typed])
        do {
            let restored = try await Task.detached {
                try Backup.restore(file, passwords: passwords, into: store)
                return try store.load()
            }.value
            guard let restored else { return .failed }
            if let code {
                // It is in the person's hands already, so nothing has to be printed again.
                try? BackupKeys.store(code)
                try? store.setSavedKey(BackupKeys.name(of: code))
            }
            show(restored)
            return .done
        } catch Backup.Problem.wrongKey {
            if !typed.isEmpty { errorMessage = "That does not open this backup. Look for a mistyped character, or an older code." }
            return .needsCode
        } catch BackupArchive.Problem.notABackup {
            errorMessage = "This is not an Advocatra backup."
        } catch {
            errorMessage = "This backup is damaged or incomplete. Nothing was restored."
        }
        return .failed
    }

    /// From a folder that can be read without the app. It has no lock of ours, so there is no code to ask for.
    func restore(folder mark: Data, day: String) async -> Bool {
        guard stage == .welcome || stage == .damaged else { return false }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        if stage == .damaged { guard await DeviceLock.ask("Restore your client files") else { return false } }
        let store = store
        do {
            let restored = try await Task.detached {
                try Backup.restore(folder: mark, day: day, into: store)
                return try store.load()
            }.value
            guard let restored else { return false }
            show(restored)
            return true
        } catch Backup.Problem.incomplete {
            errorMessage = "A document of that day is missing in the folder. Try another day. Nothing was restored."
        } catch {
            errorMessage = "The folder could not be read. Is this device online, so that iCloud can load the files? Nothing was restored."
        }
        return false
    }

    var today: String {
        #if DEBUG
        if Demo.isOn { return DemoPractice.today }
        #endif
        return CaseDay.string(from: Date(), calendar: .current)
    }
    var timestamp: String { ISO8601DateFormatter().string(from: Date()) }
    func newId() -> String { UUID().uuidString }
}
