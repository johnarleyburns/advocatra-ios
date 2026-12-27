// SPDX-License-Identifier: AGPL-3.0-only
//
// The records on this device are the only ones there are, apart from backups:
// nothing here makes a network call, and no server of ours exists (docs/PLAN.md).
//
// Real Face ID and filesystem calls mean this is checked by the owner on his
// phone. Decisions that matter belong in AdvocatraCore or AdvocatraStorage,
// where they are tested.
import AdvocatraCore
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

    private let store: PracticeStore
    private var leftAt: Date?

    init(store: PracticeStore = .default) {
        self.store = store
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
            errorMessage = "The records on this device could not be read. Nothing was changed."
            stage = .locked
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

    func cameBack() async {
        guard let leftAt else { return }
        self.leftAt = nil
        if Date().timeIntervalSince(leftAt) > Self.lockAfterSeconds { lock() }
        await open()
    }

    #if DEBUG
    /// Fills a throwaway folder with the demo practice. A simulator has no passcode, so nothing is asked.
    func openDemo() throws {
        try store.setLastBackup(DemoPractice.today)
        var demo = try DemoPractice.records()
        if Demo.screen == .education || Demo.screen == .course { demo.education = DemoPractice.education }
        if Demo.screen == .study { try DemoPractice.addStudyClient(to: &demo) }
        try store.save(demo)
        show(demo)
        try Demo.addPapers(to: self)
        try Demo.addForm(to: self)
        Demo.addCertificate(to: self)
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
        pdf: Data, title: String, type: CaseDocumentType, clientId: String, matterId: String?, taxYear: Int?
    ) -> Bool {
        file(pdf) { records, ref in
            records.save(
                CaseDocument(
                    id: newId(), taxpayerId: clientId, matterId: matterId, type: type, taxYear: taxYear,
                    description: title, fileRef: ref, uploadedAt: timestamp))
        }
    }

    /// With a certificate, that PDF takes the place of the one it had.
    func save(_ course: CECourse, certificate: Data?) -> Bool {
        guard let certificate else { return save { $0.education?.save(course) } }
        return file(certificate) { records, ref in
            var course = course
            course.certificate = ref
            records.education?.save(course)
        }
    }

    /// Puts the PDF on disk, then the change that points to it.
    private func file(_ pdf: Data, _ change: (inout PracticeRecords, String) throws -> Void) -> Bool {
        guard stage == .open else {
            saveError = "Advocatra is locked."
            return false
        }
        let ref: String
        do {
            ref = try store.saveDocument(pdf)
        } catch {
            saveError = "The document could not be saved."
            return false
        }
        let saved = save { try change(&$0, ref) }
        // The same PDF may be filed somewhere else already.
        if !saved, !records.fileRefs.contains(ref) { store.deleteDocument(ref) }
        return saved
    }

    func pdf(of document: CaseDocument) -> Data? { pdf(ref: document.fileRef) }

    func pdf(ref: String) -> Data? {
        guard stage == .open else { return nil }
        return try? store.loadDocument(ref)
    }

    // MARK: Backups

    private(set) var lastBackup: String?

    var backupReminder: String? {
        backupProblem
            ?? BackupReminder.text(
                lastBackup: lastBackup, today: today, clientCount: records.taxpayers.count, isCurrent: isBackedUp)
    }

    /// Nil while backups are only made by hand.
    private(set) var backupPlan: BackupPlan?
    private(set) var backupProblem: String?
    private(set) var isBackingUp = false
    /// Nothing changed since the last backup in the folder.
    private var isBackedUp = false

    /// Begins with the first backup, so that a folder that does not work is noticed now.
    /// Without a password, anyone who has a backup can read it.
    func backUpByItself(in folder: URL, password: String?) async {
        backupProblem = nil
        do {
            if let password {
                try DeviceSecret.backupPassword.store(Data(password.utf8))
            } else {
                DeviceSecret.backupPassword.forget()
            }
        } catch {
            return backupProblem = "This device could not keep the password safely."
        }
        do {
            let (mark, name) = try BackupFolder.remember(folder)
            let plan = BackupPlan(mark: mark, folder: name, isLocked: password != nil)
            try store.saveBackupPlan(plan)
            backupPlan = plan
        } catch {
            return backupProblem = "That folder cannot be used. Please choose another one."
        }
        await backUp(evenIfUnchanged: true)
    }

    /// The files stay where they are.
    func stopBackingUp() {
        try? store.saveBackupPlan(nil)
        DeviceSecret.backupPassword.forget()
        backupPlan = nil
        backupProblem = nil
        isBackedUp = false
    }

    private var backupPassword: String? {
        DeviceSecret.backupPassword.load().map { String(decoding: $0, as: UTF8.self) }
    }

    /// When the app is opened and when it is left, if there is something new.
    func backUp(evenIfUnchanged: Bool = false) async {
        guard stage == .open, let plan = backupPlan, !isBackingUp, evenIfUnchanged || !isBackedUp else { return }
        isBackingUp = true
        defer { isBackingUp = false }
        let (store, day, password) = (store, today, plan.isLocked ? backupPassword : nil)
        do {
            let done = try await Task.detached(priority: .utility) {
                try Backup.run(plan, from: store, password: password, today: day)
            }.value
            // Turned off, or moved to another folder, in the meantime.
            guard backupPlan?.mark == plan.mark else { return }
            try store.saveBackupPlan(done)
            backupPlan = done
            backupProblem = nil
            isBackedUp = done.contents == store.digest()
            backupWasSaved()
            if stage == .open { scheduleReminders() }
        } catch Backup.Problem.needsPassword {
            backupProblem = "This device no longer has the password for your backups. Turn backups off and on again."
        } catch {
            backupProblem = "The backup could not be saved in \(plan.folder)"
        }
    }

    /// One file to put anywhere. With backups on, it is locked the same way as those.
    func makeBackup(password: String?) async -> Data? {
        guard stage == .open else { return nil }
        var password = password
        if let backupPlan {
            password = backupPlan.isLocked ? backupPassword : nil
            if backupPlan.isLocked, password == nil {
                backupProblem = "This device no longer has the password for your backups. Turn backups off and on again."
                return nil
            }
        }
        let (store, day, secret) = (store, today, password)
        backupProblem = nil
        let file = await Task.detached { try? Backup.make(from: store, password: secret, today: day) }.value
        if file == nil {
            backupProblem = "The backup was not made, because a record or document could not be read."
        }
        return file
    }

    func backupWasSaved() {
        try? store.setLastBackup(today)
        lastBackup = store.lastBackup()
    }

    func restore(_ file: Data, password: String?) async -> Bool {
        guard stage == .welcome else { return false }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let store = store
        do {
            let restored = try await Task.detached {
                try Backup.restore(file, password: password, into: store)
                return try store.load()
            }.value
            guard let restored else { return false }
            show(restored)
            return true
        } catch Backup.Problem.wrongPassword, Backup.Problem.needsPassword {
            errorMessage = "That is not the password of this backup."
        } catch BackupArchive.Problem.notABackup {
            errorMessage = "This is not an Advocatra backup."
        } catch {
            errorMessage = "This backup is damaged or incomplete. Nothing was restored."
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
