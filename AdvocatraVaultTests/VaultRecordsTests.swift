// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import Testing

@testable import AdvocatraVault

@Suite struct VaultRecordsTests {
    @Test func emptyVaultRecordsJsonDecodesToVaultRecordsEmpty() throws {
        let decoded = try JSONDecoder().decode(VaultRecords.self, from: Data(emptyVaultRecordsJson.utf8))
        #expect(decoded == VaultRecords.empty)
    }

    @Test func missingKeysDecodeToEmptyCollectionsNotAnError() throws {
        let decoded = try JSONDecoder().decode(VaultRecords.self, from: Data("{}".utf8))
        #expect(decoded == VaultRecords.empty)
    }

    @Test func typedEncryptDecryptRoundTripsThroughRealCaseModelTypes() throws {
        // Constructed through Taxpayer's/Matter's own throwing initializers
        // -- proving validation is reused, not reinvented, for anything
        // this PR's plumbing touches.
        let taxpayer = try Taxpayer(id: "t1", type: .individual, name: "Jane Doe")
        let matter = try Matter(
            id: "m1",
            taxpayerId: "t1",
            category: .examination,
            matterType: "1040 audit",
            status: .open,
            openedDate: "2027-01-01"
        )
        let records = VaultRecords(taxpayers: [taxpayer], matters: [matter])
        let masterKeyMaterial = Data((0..<32).map { _ in UInt8.random(in: 0...255) })

        let envelope = try VaultSnapshot.encryptRecords(
            records: records,
            masterKeyMaterial: masterKeyMaterial,
            vaultId: "vault-1"
        )
        let decrypted = try VaultSnapshot.decryptRecords(
            envelope: envelope,
            masterKeyMaterial: masterKeyMaterial,
            vaultId: "vault-1"
        )

        #expect(decrypted == records)
    }

    @Test func savingAndReloadingThroughLocalVaultStoreReflectsTheMutation() throws {
        // Exercises the same primitives VaultFlowViewModel.mutate() composes
        // (encryptRecords -> saveSnapshot -> loadSnapshot -> decryptRecords)
        // -- that view model itself has no automated test target yet (see
        // CLAUDE.md: Keychain/UI behaviour needs manual device
        // verification), so this is the closest equivalent coverage for
        // "a write persists and is reflected on the next load."
        let store = LocalVaultStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        let masterKeyMaterial = Data((0..<32).map { _ in UInt8.random(in: 0...255) })
        let vaultId = "vault-1"

        let taxpayer = try Taxpayer(id: "t1", type: .individual, name: "Jane Doe")
        let updated = VaultRecords(taxpayers: [taxpayer])
        let envelope = try VaultSnapshot.encryptRecords(
            records: updated,
            masterKeyMaterial: masterKeyMaterial,
            vaultId: vaultId
        )
        try store.saveSnapshot(envelope)

        let reloadedEnvelope = try store.loadSnapshot()
        let reloaded = try VaultSnapshot.decryptRecords(
            envelope: reloadedEnvelope!,
            masterKeyMaterial: masterKeyMaterial,
            vaultId: vaultId
        )
        #expect(reloaded == updated)
    }
}
