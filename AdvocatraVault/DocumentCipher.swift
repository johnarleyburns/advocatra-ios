// SPDX-License-Identifier: AGPL-3.0-only
import CryptoKit
import Foundation

/// Encrypts one document file. The bytes are `ADVDOC1`, then nonce, ciphertext
/// and tag as AES-GCM lays them out. The key is not the one for the records,
/// and the vault's id is authenticated.
public enum DocumentCipher {
    private static let magic = Data("ADVDOC1".utf8)

    public static func encrypt(_ plain: Data, masterKeyMaterial: Data, vaultId: String) throws -> Data {
        let key = DataKey.derive(masterKeyMaterial: masterKeyMaterial, purpose: .documents)
        let box = try AES.GCM.seal(plain, using: key, authenticating: aad(vaultId))
        guard let combined = box.combined else { throw DocumentProblem.damaged }
        return magic + combined
    }

    public static func decrypt(_ file: Data, masterKeyMaterial: Data, vaultId: String) throws -> Data {
        guard file.starts(with: magic) else { throw DocumentProblem.damaged }
        let key = DataKey.derive(masterKeyMaterial: masterKeyMaterial, purpose: .documents)
        let box = try AES.GCM.SealedBox(combined: file.dropFirst(magic.count))
        return try AES.GCM.open(box, using: key, authenticating: aad(vaultId))
    }

    private static func aad(_ vaultId: String) -> Data {
        Envelope.canonicalAad(EnvelopeAad(vaultId: vaultId, purpose: .documents, schemaVersion: 1))
    }
}
