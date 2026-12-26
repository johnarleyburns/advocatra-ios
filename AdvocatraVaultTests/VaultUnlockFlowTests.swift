// SPDX-License-Identifier: AGPL-3.0-only
//
// Create, save, unlock and read as one sequence, the way a relaunch does it.
import AdvocatraCore
import Foundation
import Testing

@testable import AdvocatraVault

@Suite struct VaultUnlockFlowTests {
    @Test func aSavedVaultOpensAgainWithThePassphraseAndWithTheRecoveryCode() throws {
        let store = LocalVaultStore(
            directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        let created = try VaultAccess.createVault(
            vaultId: "vault-1",
            appVersion: "0.1.0",
            createdAt: "2027-01-01T00:00:00Z",
            passphrase: "correct horse battery staple"
        )
        let records = VaultRecords(taxpayers: [try Taxpayer(id: "t1", type: .individual, name: "Ada Example")])
        try store.saveManifest(created.manifest)
        try store.saveSnapshot(
            VaultSnapshot.encryptRecords(
                records: records, masterKeyMaterial: created.masterKeyMaterial, vaultId: "vault-1"))

        let manifest = try #require(try store.loadManifest())
        let snapshot = try #require(try store.loadSnapshot())
        let keys = [
            try VaultAccess.unlockWithPassphrase(manifest: manifest, passphrase: "correct horse battery staple"),
            try VaultAccess.unlockWithRecoveryCode(manifest: manifest, recoveryCode: created.recoveryCode),
        ]
        for key in keys {
            let opened = try VaultSnapshot.decryptRecords(
                envelope: snapshot, masterKeyMaterial: key, vaultId: manifest.vaultId)
            #expect(opened == records)
        }
    }

    /// Manifests written while the app still had cloud sync carry one more field.
    @Test func aManifestFromTheCloudSyncBuildsStillOpens() throws {
        let created = try VaultAccess.createVault(
            vaultId: "vault-1", appVersion: "0.1.0", createdAt: "2027-01-01T00:00:00Z", passphrase: "old build")
        var json = String(decoding: try JSONEncoder().encode(created.manifest), as: UTF8.self)
        json.removeLast()
        json += #","lastSyncedRevision":3}"#
        let old = try JSONDecoder().decode(VaultManifest.self, from: Data(json.utf8))
        #expect(old == created.manifest)
    }
}
