// SPDX-License-Identifier: AGPL-3.0-only
//
// Local-first, per advocatra's TECHNICAL-DESIGN.md §5: "Vault lives:
// on-device, authoritative; optionally also synced to the cloud." The
// default path (bootstrap/createVault/unlockVault) never makes a
// network call. Cloud sync is a separate, explicit, optional action
// (enableCloudSync) reachable from the connected screen, not a gate in
// front of the vault.
//
// Business logic lives here, not in the views, so it stays testable in
// principle — though the real Keychain/filesystem calls mean most of
// this is only verified by the owner on a real device, not by
// AdvocatraVaultTests (which exercises AdvocatraVault's own logic
// against fakes/temp directories, not this view model).
import AdvocatraVault
import Foundation
import Observation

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

    private static let keychainAccount = "local-vault"

    var stage: Stage = .bootstrapping
    var passphrase = ""
    var passphraseConfirmation = ""
    var recoveryCodeInput = ""
    var errorMessage: String?
    var isLoading = false

    /// The vault's decrypted contents, kept in memory from the moment the
    /// vault is connected. `mutate()` is the only way case-management UI
    /// should change it — it re-encrypts and persists locally immediately,
    /// no network call (local-first, per TECHNICAL-DESIGN.md §5). This is
    /// a different flow from syncNow() below: that's a separate, optional,
    /// manual push to the cloud of whatever's already on disk.
    private(set) var records: VaultRecords = .empty

    // Cloud sync fields — only used by enableCloudSync(), an optional
    // action separate from the local vault above.
    var tenantHost = ""
    var email = ""
    var password = ""
    var totpCode = ""
    var cloudSyncResultMessage: String?

    var isCloudSyncEnabled: Bool { cloud != nil }

    private let localStore: LocalVaultStore
    private var localManifest: VaultManifest?
    private var masterKeyMaterial: Data?
    private var cloud: AdvocatraCloudClient?

    init(localStore: LocalVaultStore = .default) {
        self.localStore = localStore
    }

    /// Checks for an on-device vault and, if one exists, tries to unlock it
    /// via the Keychain-stored key (prompting Face ID/Touch ID/passcode) before
    /// falling back to manual passphrase/recovery-code entry. No network call.
    func bootstrap() async {
        do {
            guard let manifest = try localStore.loadManifest() else {
                stage = .createVault
                return
            }
            localManifest = manifest
            if let key = try? VaultKeychain.load(account: Self.keychainAccount) {
                masterKeyMaterial = key
                await loadConnectedRecords(vaultId: manifest.vaultId)
            } else {
                stage = .locked
            }
        } catch {
            errorMessage = "Could not read the local vault: \(error)"
            stage = .locked
        }
    }

    func createVault() async {
        guard !passphrase.isEmpty, passphrase == passphraseConfirmation else {
            errorMessage = "Passphrases do not match."
            return
        }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try VaultAccess.createVault(
                vaultId: UUID().uuidString,
                appVersion: "0.1.0",
                createdAt: ISO8601DateFormatter().string(from: Date()),
                passphrase: passphrase
            )
            try localStore.saveManifest(result.manifest)
            localManifest = result.manifest
            masterKeyMaterial = result.masterKeyMaterial
            try? VaultKeychain.store(masterKeyMaterial: result.masterKeyMaterial, account: Self.keychainAccount)
            stage = .showRecoveryCode(result.recoveryCode)
        } catch {
            errorMessage = "Could not create the vault: \(error)"
        }
    }

    func confirmRecoveryCodeSaved() async {
        guard let manifest = localManifest else { return }
        await loadConnectedRecords(vaultId: manifest.vaultId)
    }

    func unlockVault() async {
        guard let manifest = localManifest else { return }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let material: Data =
                if !recoveryCodeInput.isEmpty {
                    try VaultAccess.unlockWithRecoveryCode(manifest: manifest, recoveryCode: recoveryCodeInput)
                } else {
                    try VaultAccess.unlockWithPassphrase(manifest: manifest, passphrase: passphrase)
                }
            masterKeyMaterial = material
            try? VaultKeychain.store(masterKeyMaterial: material, account: Self.keychainAccount)
            await loadConnectedRecords(vaultId: manifest.vaultId)
        } catch {
            errorMessage = "Incorrect passphrase or recovery code."
        }
    }

    private func loadConnectedRecords(vaultId: String) async {
        guard let masterKeyMaterial else { return }
        do {
            records =
                if let snapshot = try localStore.loadSnapshot() {
                    try VaultSnapshot.decryptRecords(
                        envelope: snapshot,
                        masterKeyMaterial: masterKeyMaterial,
                        vaultId: vaultId
                    )
                } else {
                    .empty
                }
            stage = .connected
        } catch {
            errorMessage = "Vault unlocked, but couldn't read its contents: \(error)"
        }
    }

    enum VaultRecordsMutationError: Error {
        case vaultNotReady
    }

    /// The only way case-management UI should change the vault's records.
    /// Re-encrypts and saves locally immediately -- no network call, no
    /// lease/revision logic (this is local-first; see TECHNICAL-DESIGN.md
    /// §5). Cloud sync, if enabled, stays exactly what it already is: a
    /// separate, manual "Sync Now" action that picks up whatever's on disk
    /// next time it runs.
    func mutate(_ transform: (VaultRecords) -> VaultRecords) throws -> VaultRecords {
        guard let masterKeyMaterial, let localManifest else {
            throw VaultRecordsMutationError.vaultNotReady
        }
        let updated = transform(records)
        let envelope = try VaultSnapshot.encryptRecords(
            records: updated,
            masterKeyMaterial: masterKeyMaterial,
            vaultId: localManifest.vaultId
        )
        try localStore.saveSnapshot(envelope)
        records = updated
        return updated
    }

    /// Optional, explicit, separate from the local vault above: signs into
    /// the cloud and seeds its manifest from the local one if the account
    /// doesn't already have a vault. Never pulls or merges an existing
    /// cloud vault — that's still separate, not-yet-started work (no
    /// automatic conflict resolution, matching TECHNICAL-DESIGN.md §7).
    func enableCloudSync() async {
        guard let localManifest else { return }
        errorMessage = nil
        cloudSyncResultMessage = nil
        isLoading = true
        defer { isLoading = false }
        let client = AdvocatraCloudClient(tenantHost: tenantHost)
        do {
            try await client.login(email: email, password: password, totpCode: totpCode)
            let session = try await client.fetchSession()
            if try await client.fetchManifest() != nil {
                cloudSyncResultMessage = """
                    This account already has a cloud vault. Pulling an existing cloud vault \
                    onto this device isn't supported yet.
                    """
                return
            }
            let manifestToUpload = VaultManifest(
                vaultId: session.tenantId,
                appVersion: localManifest.appVersion,
                createdAt: localManifest.createdAt,
                keyEnvelope: localManifest.keyEnvelope,
                lastSyncedRevision: localManifest.lastSyncedRevision
            )
            let json = String(decoding: try JSONEncoder().encode(manifestToUpload), as: UTF8.self)
            try await client.putManifest(json: json)
            // The manifest's vaultId just changed (local UUID -> the server's
            // tenantId) -- every future encrypt/decrypt on this device must use
            // the same vaultId the cloud manifest now carries, or AAD checks
            // would fail against anything another client of this tenant wrote.
            self.localManifest = manifestToUpload
            try? localStore.saveManifest(manifestToUpload)
            cloud = client
            cloudSyncResultMessage = "Cloud sync enabled. Your vault key is backed up — tap Sync Now to push your data."
        } catch {
            errorMessage = "Could not enable cloud sync: \(error)"
        }
    }

    /// Pushes the in-memory records (whatever mutate() has built up so far,
    /// or the empty shape if nothing has been added yet) to the cloud,
    /// honoring the single-editing-lease and reject-stale-revision rules
    /// per TECHNICAL-DESIGN.md §7. Requires enableCloudSync() to have run
    /// first. A conflict (another device editing, or this device being
    /// behind) is reported, never silently resolved.
    func syncNow() async {
        guard let cloud, let localManifest, let masterKeyMaterial else {
            cloudSyncResultMessage = "Enable cloud sync first."
            return
        }
        errorMessage = nil
        cloudSyncResultMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let deviceId = try localStore.deviceId()
            _ = try await cloud.acquireLease(deviceId: deviceId)

            // records is always the current in-memory truth (loaded at
            // connect time, kept current by mutate()) -- no need to
            // re-decrypt the local snapshot or fall back to the empty-shape
            // constant now that a typed encode exists.
            let envelope = try VaultSnapshot.encryptRecords(
                records: records,
                masterKeyMaterial: masterKeyMaterial,
                vaultId: localManifest.vaultId
            )
            let newRevision = try await cloud.uploadSnapshot(
                deviceId: deviceId,
                baseRevision: localManifest.lastSyncedRevision ?? 0,
                snapshot: envelope
            )

            try localStore.saveSnapshot(envelope)
            let syncedManifest = VaultManifest(
                vaultId: localManifest.vaultId,
                appVersion: localManifest.appVersion,
                createdAt: localManifest.createdAt,
                keyEnvelope: localManifest.keyEnvelope,
                lastSyncedRevision: newRevision
            )
            self.localManifest = syncedManifest
            try localStore.saveManifest(syncedManifest)
            cloudSyncResultMessage = "Synced (revision \(newRevision))."
        } catch let error as VaultSyncConflictError {
            cloudSyncResultMessage = "Sync conflict: \(error.message). Pull the newer revision first."
        } catch {
            errorMessage = "Could not sync: \(error)"
        }
    }
}
