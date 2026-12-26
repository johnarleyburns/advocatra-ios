// SPDX-License-Identifier: AGPL-3.0-only
//
// The vault: the only copy of the practice's records, apart from backups.
// Plain JSON on disk: the manifest holds the key only in wrapped form, and
// the snapshot is an AES-GCM envelope, so neither needs a second layer.
// Excluded from iCloud backup; the app makes its own encrypted backups.
import Foundation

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

    private func readIfExists(_ url: URL) throws -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }
}
