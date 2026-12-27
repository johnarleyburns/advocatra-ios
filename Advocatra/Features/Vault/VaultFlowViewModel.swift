// SPDX-License-Identifier: AGPL-3.0-only
//
// The vault on this phone is the only one there is: nothing here makes a
// network call, and no server of ours exists (docs/PLAN.md).
//
// Real Keychain, Face ID and filesystem calls mean this is checked by the
// owner on his phone. Decisions that matter belong in AdvocatraCore or
// AdvocatraVault, where they are tested.
import AdvocatraCore
import AdvocatraVault
import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class VaultFlowViewModel {
    enum Stage: Equatable {
        case bootstrapping
        case createVault
        case locked
        case showRecoveryCode(String)
        case connected
    }

    static let minimumPassphraseLength = 12
    /// Long enough to look something up in another app without losing a
    /// half-filled form, short enough for a phone left on a desk.
    static let lockAfterSeconds: TimeInterval = 120
    nonisolated private static let keychainAccount = "local-vault"

    private(set) var stage: Stage = .bootstrapping
    var passphrase = ""
    var passphraseConfirmation = ""
    var recoveryCodeInput = ""
    var errorMessage: String?
    var saveError: String?
    private(set) var isLoading = false

    /// The vault's decrypted contents, in memory only while it is unlocked.
    private(set) var records: VaultRecords = .empty

    private let localStore: LocalVaultStore
    private var manifest: VaultManifest?
    private var masterKeyMaterial: Data?
    private var leftAt: Date?

    init(localStore: LocalVaultStore = .default) {
        self.localStore = localStore
    }

    // MARK: Opening

    func bootstrap() async {
        guard stage == .bootstrapping else { return }
        do {
            guard let found = try localStore.loadManifest() else {
                stage = .createVault
                return
            }
            manifest = found
            stage = .locked
            await unlockWithDevice()
        } catch {
            errorMessage = "The vault on this phone could not be read."
            stage = .locked
        }
    }

    /// Face ID, Touch ID or the device passcode. Quietly leaves the passphrase
    /// screen when that is cancelled or there is no key in the Keychain.
    func unlockWithDevice() async {
        guard stage == .locked, !isLoading, let manifest else { return }
        isLoading = true
        defer { isLoading = false }
        // The Keychain call waits for the person, so it must not hold the main thread.
        let key = await Task.detached { try? VaultKeychain.load(account: Self.keychainAccount) }.value
        guard let key else { return }
        open(manifest, with: key)
    }

    func createVault() async {
        guard passphrase.count >= Self.minimumPassphraseLength else {
            errorMessage = "Use at least \(Self.minimumPassphraseLength) characters. Four or five random words work well."
            return
        }
        guard passphrase == passphraseConfirmation else {
            errorMessage = "The two passphrases are not the same."
            return
        }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let secret = passphrase
        let id = UUID().uuidString
        let now = ISO8601DateFormatter().string(from: Date())
        do {
            let result = try await Task.detached {
                try VaultAccess.createVault(vaultId: id, appVersion: "0.1.0", createdAt: now, passphrase: secret)
            }.value
            try localStore.saveManifest(result.manifest)
            manifest = result.manifest
            masterKeyMaterial = result.masterKeyMaterial
            try? VaultKeychain.store(masterKeyMaterial: result.masterKeyMaterial, account: Self.keychainAccount)
            forgetSecrets()
            stage = .showRecoveryCode(result.recoveryCode)
        } catch {
            errorMessage = "The vault could not be created."
        }
    }

    func confirmRecoveryCodeSaved() {
        guard let manifest, let masterKeyMaterial else { return }
        open(manifest, with: masterKeyMaterial)
    }

    func unlockVault() async {
        guard let manifest, !isLoading else { return }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let (secret, code) = (passphrase, recoveryCodeInput)
        do {
            let key = try await Task.detached {
                code.isEmpty
                    ? try VaultAccess.unlockWithPassphrase(manifest: manifest, passphrase: secret)
                    : try VaultAccess.unlockWithRecoveryCode(manifest: manifest, recoveryCode: code)
            }.value
            open(manifest, with: key)
            keepKey()
        } catch {
            errorMessage = code.isEmpty ? "That is not the passphrase." : "That is not the recovery code."
        }
    }

    private func open(_ manifest: VaultManifest, with key: Data) {
        do {
            records =
                if let snapshot = try localStore.loadSnapshot() {
                    try VaultSnapshot.decryptRecords(
                        envelope: snapshot, masterKeyMaterial: key, vaultId: manifest.vaultId)
                } else {
                    .empty
                }
            masterKeyMaterial = key
            errorMessage = nil
            forgetSecrets()
            lastBackup = localStore.lastBackup()
            backupPlan = localStore.loadBackupPlan()
            isBackedUp = backupPlan?.contents != nil && backupPlan?.contents == localStore.snapshotDigest()
            stage = .connected
            scheduleReminders()
            Task { await backUp() }
            // A restored vault can want reminders on a phone that has not been asked yet.
            if records.practice.remindersOn == true { Task { await allowReminders() } }
        } catch {
            // Never carry on with empty records here: the next save would replace the real ones.
            masterKeyMaterial = nil
            errorMessage = "The vault opened, but its records could not be read. Nothing was changed."
            stage = .locked
        }
    }

    /// Asks once, then schedules again: iOS refuses reminders added before it was allowed to show them.
    @discardableResult
    func allowReminders() async -> Bool {
        let allowed = await Reminders.ask()
        if allowed, stage == .connected { scheduleReminders() }
        return allowed
    }

    private func forgetSecrets() {
        passphrase = ""
        passphraseConfirmation = ""
        recoveryCodeInput = ""
    }

    // MARK: Locking

    func lock() {
        guard stage == .connected else { return }
        masterKeyMaterial = nil
        records = .empty
        stage = .locked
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

    /// For Face ID the next time, with or without the phone's passcode beside it.
    private func keepKey() {
        guard stage == .connected, let masterKeyMaterial else { return }
        try? VaultKeychain.store(
            masterKeyMaterial: masterKeyMaterial, account: Self.keychainAccount,
            biometryOnly: records.practice.biometryOnly == true)
    }

    func setBiometryOnly(_ on: Bool) {
        if save({ $0.practice.biometryOnly = on }) { keepKey() }
    }

    private func scheduleReminders() {
        Reminders.schedule(records, lastBackup: lastBackup, isBackedUp: isBackedUp, today: today)
    }

    func cameBack() async {
        guard let leftAt else { return }
        self.leftAt = nil
        if Date().timeIntervalSince(leftAt) > Self.lockAfterSeconds { lock() }
        await unlockWithDevice()
    }

    #if DEBUG
    /// Fills a new vault in a throwaway folder with the demo practice.
    func openDemo() throws {
        let created = try VaultAccess.createVault(
            vaultId: "demo", appVersion: "demo", createdAt: timestamp, passphrase: "demo practice")
        try localStore.saveManifest(created.manifest)
        try localStore.setLastBackup(DemoPractice.today)
        manifest = created.manifest
        open(created.manifest, with: created.masterKeyMaterial)
        let demo = try DemoPractice.records()
        save { $0 = demo }
        try Demo.addPapers(to: self)
        try Demo.addForm(to: self)
    }
    #endif

    // MARK: Changing

    /// The only way a screen changes the records. The change is on disk before
    /// it shows; if it cannot be saved, nothing changes and the person is told.
    @discardableResult
    func save(_ change: (inout VaultRecords) throws -> Void) -> Bool {
        guard let masterKeyMaterial, let manifest else {
            saveError = "The vault is locked."
            return false
        }
        do {
            var updated = records
            try change(&updated)
            guard updated != records else { return true }
            let envelope = try VaultSnapshot.encryptRecords(
                records: updated, masterKeyMaterial: masterKeyMaterial, vaultId: manifest.vaultId)
            try localStore.saveSnapshot(envelope)
            // A deleted document is erased, but only once no record on disk needs it.
            for ref in updated.documentRefsMissing(since: records) { localStore.deleteDocument(ref) }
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

    /// Encrypts a PDF into the vault and files it. The plain bytes are never written to disk.
    @discardableResult
    func addDocument(
        pdf: Data, title: String, type: CaseDocumentType, clientId: String, matterId: String?, taxYear: Int?
    ) -> Bool {
        guard let masterKeyMaterial, let manifest else {
            saveError = "The vault is locked."
            return false
        }
        let ref: String
        do {
            ref = try localStore.saveDocument(
                encrypted: DocumentCipher.encrypt(
                    pdf, masterKeyMaterial: masterKeyMaterial, vaultId: manifest.vaultId))
        } catch {
            saveError = "The document could not be saved."
            return false
        }
        let saved = save {
            $0.save(
                CaseDocument(
                    id: newId(), taxpayerId: clientId, matterId: matterId, type: type, taxYear: taxYear,
                    description: title, encryptedObjectRef: ref, uploadedAt: timestamp))
        }
        if !saved { localStore.deleteDocument(ref) }
        return saved
    }

    func pdf(of document: CaseDocument) -> Data? {
        guard let masterKeyMaterial, let manifest,
            let file = try? localStore.loadDocument(document.encryptedObjectRef)
        else { return nil }
        return try? DocumentCipher.decrypt(file, masterKeyMaterial: masterKeyMaterial, vaultId: manifest.vaultId)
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
    func backUpByItself(in folder: URL) async {
        do {
            let (mark, name) = try BackupFolder.remember(folder)
            let plan = BackupPlan(mark: mark, folder: name)
            try localStore.saveBackupPlan(plan)
            backupPlan = plan
        } catch {
            return backupProblem = "That folder cannot be used. Please choose another one."
        }
        await backUp(evenIfUnchanged: true)
    }

    func stopBackingUp() {
        try? localStore.saveBackupPlan(nil)
        backupPlan = nil
        backupProblem = nil
        isBackedUp = false
    }

    /// When the vault is opened and when the app is left, if there is something new.
    func backUp(evenIfUnchanged: Bool = false) async {
        guard let plan = backupPlan, let masterKeyMaterial, !isBackingUp, evenIfUnchanged || !isBackedUp else { return }
        isBackingUp = true
        defer { isBackingUp = false }
        let (store, day) = (localStore, today)
        do {
            let done = try await Task.detached(priority: .utility) {
                try VaultBackup.run(plan, from: store, masterKeyMaterial: masterKeyMaterial, today: day)
            }.value
            // Turned off, or moved to another folder, in the meantime.
            guard backupPlan?.mark == plan.mark else { return }
            try localStore.saveBackupPlan(done)
            backupPlan = done
            backupProblem = nil
            isBackedUp = done.contents == localStore.snapshotDigest()
            backupWasSaved()
            if stage == .connected { scheduleReminders() }
        } catch {
            backupProblem = "The backup could not be saved in \(plan.folder)"
        }
    }

    func makeBackup() async -> Data? {
        guard let masterKeyMaterial else { return nil }
        let store = localStore
        let file = await Task.detached {
            try? VaultBackup.make(from: store, masterKeyMaterial: masterKeyMaterial)
        }.value
        if file == nil {
            saveError = "The backup was not made, because a record or document could not be read."
        }
        return file
    }

    func backupWasSaved() {
        try? localStore.setLastBackup(today)
        lastBackup = localStore.lastBackup()
    }

    func restore(_ file: Data, secret: String) async -> Bool {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let store = localStore
        do {
            let key = try await Task.detached { try VaultBackup.restore(file, secret: secret, into: store) }.value
            guard let restored = try localStore.loadManifest() else { return false }
            manifest = restored
            open(restored, with: key)
            keepKey()
            return stage == .connected
        } catch VaultBackup.Problem.wrongSecret {
            errorMessage = "That is neither the passphrase nor the recovery code of this backup."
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
