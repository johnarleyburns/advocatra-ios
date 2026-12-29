// SPDX-License-Identifier: AGPL-3.0-only
//
// The practice's records and documents, as ordinary files. iOS encrypts them:
// complete protection keeps them closed while the device is locked. There is no
// encryption of our own on top (owner, 2026-12-27).
import AdvocatraCore
import CryptoKit
import Foundation

public enum DocumentProblem: Error {
    case missing
    case damaged
}

public struct PracticeStore: Sendable {
    private let directory: URL

    public static let `default` = PracticeStore(
        directory: FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Practice", isDirectory: true)
    )

    public init(directory: URL) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private var recordsURL: URL { directory.appendingPathComponent("records.json") }
    private var documentsURL: URL { directory.appendingPathComponent("documents", isDirectory: true) }
    private var lastBackupURL: URL { directory.appendingPathComponent("last-backup.txt") }
    private var savedKeyURL: URL { directory.appendingPathComponent("recovery-code.txt") }
    private var backupPlanURL: URL { directory.appendingPathComponent("backup-plan.json") }

    private func write(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    // MARK: Records

    /// Nil before the first use. Anything that cannot be read is an error, never nil.
    public func load() throws -> PracticeRecords? { try loadData().map(Self.decode) }

    func loadData() throws -> Data? { try readIfExists(recordsURL) }

    static func decode(_ data: Data) throws -> PracticeRecords {
        try JSONDecoder().decode(PracticeRecords.self, from: data)
    }

    /// The file is there and can be read, but what is in it makes no sense. A device that is locked is something else, and throws.
    public func isDamaged() throws -> Bool {
        guard let data = try loadData() else { return false }
        return (try? Self.decode(data)) == nil
    }

    /// Puts damaged records out of the way, without losing them. Records that open are never moved.
    func setDamagedAside() throws {
        guard try isDamaged() else { return }
        var number = 1
        func place() -> URL { directory.appendingPathComponent("records-damaged-\(number).json") }
        while FileManager.default.fileExists(atPath: place().path) { number += 1 }
        try FileManager.default.moveItem(at: recordsURL, to: place())
    }

    public func save(_ records: PracticeRecords) throws {
        let encoder = JSONEncoder()
        // The same records always make the same file.
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        try write(encoder.encode(records), to: recordsURL)
    }

    /// Changes when the records do.
    public func digest() -> String? { (try? loadData()).flatMap { $0 }.map(Self.reference) }

    // MARK: Documents

    static func reference(of pdf: Data) -> String {
        SHA256.hash(data: pdf).map { String(format: "%02x", $0) }.joined()
    }

    /// Returns the name it can be found under: the SHA-256 of its bytes. No title
    /// or client shows in it. The same PDF filed twice is one file.
    @discardableResult
    public func saveDocument(_ pdf: Data) throws -> String {
        let ref = Self.reference(of: pdf)
        try FileManager.default.createDirectory(at: documentsURL, withIntermediateDirectories: true)
        try write(pdf, to: documentURL(ref))
        return ref
    }

    public func loadDocument(_ ref: String) throws -> Data {
        guard BackupArchive.isReference(ref), let pdf = try readIfExists(documentURL(ref)) else {
            throw DocumentProblem.missing
        }
        guard Self.reference(of: pdf) == ref else { throw DocumentProblem.damaged }
        return pdf
    }

    public func deleteDocument(_ ref: String) {
        guard BackupArchive.isReference(ref) else { return }
        try? FileManager.default.removeItem(at: documentURL(ref))
    }

    private func documentURL(_ ref: String) -> URL { documentsURL.appendingPathComponent("\(ref).pdf") }

    // MARK: Backups

    public func lastBackup() -> String? {
        (try? readIfExists(lastBackupURL)).flatMap { $0 }.map { String(decoding: $0, as: UTF8.self) }
    }

    public func setLastBackup(_ day: String) throws { try write(Data(day.utf8), to: lastBackupURL) }

    /// The name of the recovery code that the person has shown to have saved. Never the code.
    public func savedKey() -> String? {
        (try? readIfExists(savedKeyURL)).flatMap { $0 }.map { String(decoding: $0, as: UTF8.self) }
    }

    public func setSavedKey(_ name: String) throws { try write(Data(name.utf8), to: savedKeyURL) }

    public func loadBackupPlan() -> BackupPlan? {
        (try? readIfExists(backupPlanURL)).flatMap { $0 }.flatMap { try? JSONDecoder().decode(BackupPlan.self, from: $0) }
    }

    /// Nil turns backups off. The files in the folder stay.
    public func saveBackupPlan(_ plan: BackupPlan?) throws {
        if let plan {
            try write(JSONEncoder().encode(plan), to: backupPlanURL)
        } else if FileManager.default.fileExists(atPath: backupPlanURL.path) {
            try FileManager.default.removeItem(at: backupPlanURL)
        }
    }

    private func readIfExists(_ url: URL) throws -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }
}
