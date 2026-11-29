// SPDX-License-Identifier: AGPL-3.0-only
//
// Mirrors packages/vault/src/snapshot.ts's decryptVaultSnapshot/
// encryptVaultSnapshot: derive the "records" purpose data key from the
// master key, then decrypt/encrypt the envelope. Three decode shapes
// exist for different callers: a summary (counts only), the raw bytes,
// and the full typed VaultRecords.
import Foundation

/// The records schema version bound into the envelope's AAD — must match
/// RECORDS_SCHEMA_VERSION in packages/vault/src/snapshot.ts.
public let recordsSchemaVersion = 1

/// Mirrors packages/vault/src/records.ts's emptyVaultRecords() JSON shape exactly.
public let emptyVaultRecordsJson =
    #"""
    {"taxpayers":[],"matters":[],"documents":[],"correspondence":[],"tasks":[],"activity":[],"billing":{"feeSchedules":[],"engagements":[],"timeEntries":[],"retainers":[],"invoices":[],"payments":[]}}
    """#

public enum VaultSnapshot {
    public static func decryptRecordsSummary(
        envelope: EncryptedEnvelope,
        masterKeyMaterial: Data,
        vaultId: String
    ) throws -> VaultRecordsSummary {
        let plaintext = try decryptRecordsRaw(envelope: envelope, masterKeyMaterial: masterKeyMaterial, vaultId: vaultId)
        return try JSONDecoder().decode(VaultRecordsSummary.self, from: plaintext)
    }

    /// Full typed decode — mirrors decryptVaultSnapshot including its
    /// VaultRecordsSchema.parse() step.
    public static func decryptRecords(
        envelope: EncryptedEnvelope,
        masterKeyMaterial: Data,
        vaultId: String
    ) throws -> VaultRecords {
        let plaintext = try decryptRecordsRaw(envelope: envelope, masterKeyMaterial: masterKeyMaterial, vaultId: vaultId)
        return try JSONDecoder().decode(VaultRecords.self, from: plaintext)
    }

    /// The raw decrypted records JSON — mirrors decryptVaultSnapshot before its
    /// VaultRecordsSchema.parse() step (kept alongside the typed decode above
    /// for callers that only need the raw bytes, e.g. re-uploading an
    /// unchanged snapshot without round-tripping through a decode/encode).
    public static func decryptRecordsRaw(
        envelope: EncryptedEnvelope,
        masterKeyMaterial: Data,
        vaultId: String
    ) throws -> Data {
        let key = DataKey.derive(masterKeyMaterial: masterKeyMaterial, purpose: .records)
        let expectedAad = EnvelopeAad(vaultId: vaultId, purpose: .records, schemaVersion: recordsSchemaVersion)
        return try Envelope.decrypt(envelope, key: key, expectedAad: expectedAad)
    }

    /// Mirrors encryptVaultSnapshot: encrypt arbitrary records JSON bytes under the
    /// "records" purpose key, bound to vaultId.
    public static func encryptRecords(
        json: Data,
        masterKeyMaterial: Data,
        vaultId: String
    ) throws -> EncryptedEnvelope {
        let key = DataKey.derive(masterKeyMaterial: masterKeyMaterial, purpose: .records)
        let aad = EnvelopeAad(vaultId: vaultId, purpose: .records, schemaVersion: recordsSchemaVersion)
        return try Envelope.encrypt(plaintext: json, key: key, aad: aad)
    }

    /// Full typed encode, mirroring encryptVaultSnapshot including its
    /// JSON.stringify(records) step.
    public static func encryptRecords(
        records: VaultRecords,
        masterKeyMaterial: Data,
        vaultId: String
    ) throws -> EncryptedEnvelope {
        let json = try JSONEncoder().encode(records)
        return try encryptRecords(json: json, masterKeyMaterial: masterKeyMaterial, vaultId: vaultId)
    }
}
