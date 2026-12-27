// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// Everything the practice keeps, as an ordinary ZIP file: `records.json`, and
/// each document as a PDF in `documents`. Any computer can open it. A password
/// is put around it with `Age`.
public struct BackupArchive: Sendable, Equatable {
    public enum Problem: Error, Equatable {
        case notABackup
        case damaged
        case tooLarge
    }

    public var records: Data
    /// PDFs by reference (64 hexadecimal digits).
    public var documents: [String: Data]

    private static let recordsName = "records.json"

    public init(records: Data, documents: [String: Data]) {
        self.records = records
        self.documents = documents
    }

    public func encoded(on day: String) throws(Problem) -> Data {
        let papers = documents.sorted { $0.key < $1.key }.map { (name: "documents/\($0.key).pdf", data: $0.value) }
        do {
            return try Zip.pack([(Self.recordsName, records)] + papers, day: day)
        } catch {
            throw .tooLarge
        }
    }

    public init(reading file: Data) throws(Problem) {
        guard Zip.isArchive(file) else { throw .notABackup }
        guard let entries = try? Zip.unpack(file) else { throw .damaged }
        var records: Data?
        var documents: [String: Data] = [:]
        for (name, data) in entries {
            if name == Self.recordsName {
                guard records == nil else { throw .damaged }
                records = data
            } else if let ref = Self.reference(in: name) {
                documents[ref] = data
            } else {
                throw .notABackup
            }
        }
        guard let records else { throw .notABackup }
        self.init(records: records, documents: documents)
    }

    private static func reference(in name: String) -> String? {
        guard name.hasPrefix("documents/"), name.hasSuffix(".pdf") else { return nil }
        let ref = String(name.dropFirst(10).dropLast(4))
        return isReference(ref) ? ref : nil
    }

    /// References become file names, so nothing else may pass.
    public static func isReference(_ text: some StringProtocol) -> Bool {
        text.utf8.count == 64 && text.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }
}

public enum BackupPassword {
    public static let shortest = 8

    /// Why these cannot be used, or nil when they can.
    public static func problem(_ password: String, again: String) -> String? {
        if password.count < shortest { return "Use at least \(shortest) characters." }
        return password == again ? nil : "The two passwords are not the same."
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
