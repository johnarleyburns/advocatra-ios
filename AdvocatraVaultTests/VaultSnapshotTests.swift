// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import Testing

@testable import AdvocatraVault

@Suite struct VaultSnapshotTests {
    @Test func encryptRecordsDecryptsBackToTheSamePlaintext() throws {
        let masterKeyMaterial = Data((0..<32).map { _ in UInt8.random(in: 0...255) })
        let json = Data(#"{"taxpayers":[{"id":"t1"}],"matters":[],"documents":[]}"#.utf8)
        let envelope = try VaultSnapshot.encryptRecords(json: json, masterKeyMaterial: masterKeyMaterial, vaultId: "vault-1")
        let decrypted = try VaultSnapshot.decryptRecordsRaw(
            envelope: envelope,
            masterKeyMaterial: masterKeyMaterial,
            vaultId: "vault-1"
        )
        #expect(decrypted == json)
    }

    @Test func emptyVaultRecordsJsonDecodesToNoRecords() throws {
        let records = try JSONDecoder().decode(VaultRecords.self, from: Data(emptyVaultRecordsJson.utf8))
        #expect(records == .empty)
    }
}
