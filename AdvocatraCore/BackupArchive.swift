// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// One file with everything in a vault. It holds only what is on disk already,
/// so every record and document in it is still encrypted, and the same
/// passphrase or recovery code opens it.
///
/// Layout, integers big-endian: `ADVOCATRA-BACKUP-1\n`, a UInt32 count, then for
/// each entry a UInt16 name length, the name, a UInt64 size and the bytes.
public struct BackupArchive: Sendable, Equatable {
    public enum Problem: Error, Equatable {
        case notABackup
        case damaged
    }

    public var manifest: Data
    public var snapshot: Data?
    /// Encrypted document files by reference (64 hexadecimal digits).
    public var documents: [String: Data]

    private static let magic = Data("ADVOCATRA-BACKUP-1\n".utf8)

    public init(manifest: Data, snapshot: Data?, documents: [String: Data]) {
        self.manifest = manifest
        self.snapshot = snapshot
        self.documents = documents
    }

    public func encoded() -> Data {
        var entries = [("manifest.json", manifest)]
        if let snapshot { entries.append(("snapshot.json", snapshot)) }
        entries += documents.sorted { $0.key < $1.key }.map { ("documents/\($0.key)", $0.value) }

        var file = Self.magic
        file.appendInteger(UInt32(entries.count))
        for (name, bytes) in entries {
            file.appendInteger(UInt16(name.utf8.count))
            file.append(contentsOf: name.utf8)
            file.appendInteger(UInt64(bytes.count))
            file.append(bytes)
        }
        return file
    }

    public init(reading file: Data) throws(Problem) {
        guard file.starts(with: Self.magic) else { throw .notABackup }
        var rest = file.dropFirst(Self.magic.count)
        var manifest: Data?
        var snapshot: Data?
        var documents: [String: Data] = [:]

        func take(_ count: Int) throws(Problem) -> Data {
            guard count >= 0, count <= rest.count else { throw .damaged }
            defer { rest = rest.dropFirst(count) }
            return Data(rest.prefix(count))
        }
        func integer(_ bytes: Int) throws(Problem) -> UInt64 {
            try take(bytes).reduce(0) { $0 << 8 | UInt64($1) }
        }

        for _ in 0..<(try integer(4)) {
            let nameLength = Int(try integer(2))
            let name = String(decoding: try take(nameLength), as: UTF8.self)
            guard let size = Int(exactly: try integer(8)) else { throw .damaged }
            let bytes = try take(size)
            if name == "manifest.json", manifest == nil {
                manifest = bytes
            } else if name == "snapshot.json", snapshot == nil {
                snapshot = bytes
            } else if name.hasPrefix("documents/"), Self.isReference(name.dropFirst(10)) {
                documents[String(name.dropFirst(10))] = bytes
            } else {
                throw .damaged
            }
        }
        guard rest.isEmpty, let manifest else { throw .damaged }
        self.init(manifest: manifest, snapshot: snapshot, documents: documents)
    }

    /// References become file names, so nothing else may pass.
    public static func isReference(_ text: some StringProtocol) -> Bool {
        text.utf8.count == 64 && text.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }
}

extension Data {
    fileprivate mutating func appendInteger(_ value: some FixedWidthInteger) {
        Swift.withUnsafeBytes(of: value.bigEndian) { append(contentsOf: $0) }
    }
}

public enum BackupReminder {
    private static let days = 7
    /// It shows on a locked phone, so it names nobody.
    public static let notification = "Advocatra has not been backed up for a week."

    /// Nil when there is nothing to say. `isCurrent` says that nothing changed since the last one.
    public static func text(lastBackup: String?, today: String, clientCount: Int, isCurrent: Bool = false) -> String? {
        guard clientCount > 0, !isCurrent else { return nil }
        guard let lastBackup, let passed = CaseDay.days(from: lastBackup, to: today) else { return "Not backed up yet" }
        return passed >= days ? "Last backup \(passed) days ago" : nil
    }

    /// The day for a notification, no sooner than `first`.
    public static func day(lastBackup: String?, clientCount: Int, from first: String) -> String? {
        guard clientCount > 0 else { return nil }
        guard let lastBackup, let due = CaseDay.adding(days, to: lastBackup) else { return first }
        return max(first, due)
    }
}
