// SPDX-License-Identifier: AGPL-3.0-only
//
// The vault on this phone is the only one there is: nothing here makes a
// network call, and no server of ours exists (docs/PLAN.md).
//
// Real Keychain, Face ID and filesystem calls mean this is checked by the
// owner on his phone. Decisions that matter belong in AdvocatraCore or
// AdvocatraVault, where they are tested.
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
    /// should change it — it re-encrypts and saves immediately.
    private(set) var records: VaultRecords = .empty

    private let localStore: LocalVaultStore
    private var localManifest: VaultManifest?
    private var masterKeyMaterial: Data?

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
    /// Re-encrypts and saves before the change shows on screen.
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
}
