// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation

public enum VaultBackup {
    public enum Problem: Error, Equatable {
        case vaultAlreadyHere
        case wrongSecret
        case incomplete
    }

    /// Everything on disk in one file, opened again and checked before it is
    /// handed over: a backup that cannot be restored is worse than none.
    public static func make(from store: LocalVaultStore, masterKeyMaterial: Data) throws -> Data {
        guard let manifest = try store.loadManifest() else { throw Problem.incomplete }
        let snapshot = try store.loadSnapshot()
        let records = try records(in: snapshot, masterKeyMaterial, manifest)
        var documents: [String: Data] = [:]
        for ref in records.documents.map(\.encryptedObjectRef) { documents[ref] = try store.loadDocument(ref) }
        let archive = BackupArchive(
            manifest: try JSONEncoder().encode(manifest), snapshot: try snapshot.map { try JSONEncoder().encode($0) },
            documents: documents)
        let file = archive.encoded()
        _ = try check(BackupArchive(reading: file), masterKeyMaterial: masterKeyMaterial)
        return file
    }

    /// Puts a backup on a phone that has no vault. Everything in it is opened
    /// first, and the manifest is written last, so a restore that is cut short
    /// leaves no half vault behind.
    public static func restore(_ file: Data, secret: String, into store: LocalVaultStore) throws -> Data {
        guard try store.loadManifest() == nil else { throw Problem.vaultAlreadyHere }
        let archive = try BackupArchive(reading: file)
        let manifest = try JSONDecoder().decode(VaultManifest.self, from: archive.manifest)
        guard
            let key = (try? VaultAccess.unlockWithPassphrase(manifest: manifest, passphrase: secret))
                ?? (try? VaultAccess.unlockWithRecoveryCode(manifest: manifest, recoveryCode: secret))
        else { throw Problem.wrongSecret }
        let snapshot = try check(archive, masterKeyMaterial: key)

        for (ref, bytes) in archive.documents where try store.saveDocument(encrypted: bytes) != ref {
            throw Problem.incomplete
        }
        if let snapshot { try store.saveSnapshot(snapshot) }
        try store.saveManifest(manifest)
        return key
    }

    @discardableResult
    private static func check(_ archive: BackupArchive, masterKeyMaterial: Data) throws -> EncryptedEnvelope? {
        let manifest = try JSONDecoder().decode(VaultManifest.self, from: archive.manifest)
        let snapshot = try archive.snapshot.map { try JSONDecoder().decode(EncryptedEnvelope.self, from: $0) }
        for document in try records(in: snapshot, masterKeyMaterial, manifest).documents {
            guard let bytes = archive.documents[document.encryptedObjectRef] else { throw Problem.incomplete }
            _ = try DocumentCipher.decrypt(bytes, masterKeyMaterial: masterKeyMaterial, vaultId: manifest.vaultId)
        }
        return snapshot
    }

    private static func records(
        in snapshot: EncryptedEnvelope?, _ key: Data, _ manifest: VaultManifest
    ) throws -> VaultRecords {
        guard let snapshot else { return .empty }
        return try VaultSnapshot.decryptRecords(
            envelope: snapshot, masterKeyMaterial: key, vaultId: manifest.vaultId)
    }
}
