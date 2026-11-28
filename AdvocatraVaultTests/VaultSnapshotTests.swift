// SPDX-License-Identifier: AGPL-3.0-only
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

    @Test func emptyVaultRecordsJsonDecodesToAnAllZeroSummary() throws {
        let summary = try JSONDecoder().decode(VaultRecordsSummary.self, from: Data(emptyVaultRecordsJson.utf8))
        #expect(summary == VaultRecordsSummary.empty)
    }

    @Test func editingLeaseRoundTripsThroughJson() throws {
        let lease = EditingLease(
            vaultId: "vault-1",
            deviceId: "device-1",
            acquiredAt: "2027-01-01T00:00:00Z",
            expiresAt: "2027-01-01T00:05:00Z"
        )
        let data = try JSONEncoder().encode(lease)
        #expect(try JSONDecoder().decode(EditingLease.self, from: data) == lease)
    }
}
