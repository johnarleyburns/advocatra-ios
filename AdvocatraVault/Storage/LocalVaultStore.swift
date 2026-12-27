// SPDX-License-Identifier: AGPL-3.0-only
//
// The vault: the only copy of the practice's records, apart from backups.
// Plain JSON on disk: the manifest holds the key only in wrapped form, and
// the snapshot is an AES-GCM envelope, so neither needs a second layer.
// Excluded from iCloud backup; the app makes its own encrypted backups.
import AdvocatraCore
import CryptoKit
import Foundation

public enum DocumentProblem: Error {
    case missing
    case damaged
}

public struct LocalVaultStore: Sendable {
    private let directory: URL

    public static let `default` = LocalVaultStore(
        directory: FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Vault", isDirectory: true)
    )

    public init(directory: URL) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var excludedDirectory = directory
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try? excludedDirectory.setResourceValues(resourceValues)
    }

    private var manifestURL: URL { directory.appendingPathComponent("manifest.json") }
    private var documentsURL: URL { directory.appendingPathComponent("documents", isDirectory: true) }
    private var lastBackupURL: URL { directory.appendingPathComponent("last-backup.txt") }
    private var backupPlanURL: URL { directory.appendingPathComponent("backup-plan.json") }
    private var snapshotURL: URL { directory.appendingPathComponent("snapshot.json") }

    public func loadManifest() throws -> VaultManifest? {
        guard let data = try readIfExists(manifestURL) else { return nil }
        return try JSONDecoder().decode(VaultManifest.self, from: data)
    }

    public func saveManifest(_ manifest: VaultManifest) throws {
        try JSONEncoder().encode(manifest).write(to: manifestURL, options: [.atomic, .completeFileProtection])
    }

    public func loadSnapshot() throws -> EncryptedEnvelope? {
        guard let data = try readIfExists(snapshotURL) else { return nil }
        return try JSONDecoder().decode(EncryptedEnvelope.self, from: data)
    }

    public func saveSnapshot(_ envelope: EncryptedEnvelope) throws {
        try JSONEncoder().encode(envelope).write(to: snapshotURL, options: [.atomic, .completeFileProtection])
    }

    // MARK: Documents

    /// Writes an already encrypted file and returns the name it can be found
    /// under: the SHA-256 of its bytes. Nothing about the document shows on disk.
    public func saveDocument(encrypted: Data) throws -> String {
        let ref = SHA256.hash(data: encrypted).map { String(format: "%02x", $0) }.joined()
        try FileManager.default.createDirectory(at: documentsURL, withIntermediateDirectories: true)
        try encrypted.write(to: documentsURL.appendingPathComponent(ref), options: [.atomic, .completeFileProtection])
        return ref
    }

    public func loadDocument(_ ref: String) throws -> Data {
        guard BackupArchive.isReference(ref), let data = try readIfExists(documentsURL.appendingPathComponent(ref))
        else { throw DocumentProblem.missing }
        guard SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == ref else {
            throw DocumentProblem.damaged
        }
        return data
    }

    public func deleteDocument(_ ref: String) {
        guard BackupArchive.isReference(ref) else { return }
        try? FileManager.default.removeItem(at: documentsURL.appendingPathComponent(ref))
    }

    // MARK: Backups

    public func lastBackup() -> String? {
        (try? readIfExists(lastBackupURL)).flatMap { $0 }.map { String(decoding: $0, as: UTF8.self) }
    }

    public func setLastBackup(_ day: String) throws {
        try Data(day.utf8).write(to: lastBackupURL, options: .atomic)
    }

    public func loadBackupPlan() -> BackupPlan? {
        (try? readIfExists(backupPlanURL)).flatMap { $0 }.flatMap { try? JSONDecoder().decode(BackupPlan.self, from: $0) }
    }

    /// Nil turns backups off. The files in the folder stay.
    public func saveBackupPlan(_ plan: BackupPlan?) throws {
        if let plan {
            try JSONEncoder().encode(plan).write(to: backupPlanURL, options: .atomic)
        } else if FileManager.default.fileExists(atPath: backupPlanURL.path) {
            try FileManager.default.removeItem(at: backupPlanURL)
        }
    }

    /// Changes with every saved change, because each one is encrypted anew.
    public func snapshotDigest() -> String? {
        (try? readIfExists(snapshotURL)).flatMap { $0 }
            .map { SHA256.hash(data: $0).map { String(format: "%02x", $0) }.joined() }
    }

    private func readIfExists(_ url: URL) throws -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }
}
