// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// Which backups stay in the folder (owner, 2026-12-26: 7 years).
public enum BackupKeeping {
    public static let years = 7
    /// The newest ones, one for each day with changes.
    public static let recent = 14

    /// Everything but the newest and the last one of each month of the past 7 years.
    public static func expired(_ days: [String], today: String) -> [String] {
        let days = Set(days).sorted()
        // Days are ISO text, so the year can be taken off as a number.
        guard let year = Int(today.prefix(4)) else { return [] }
        let oldest = "\(year - years)" + today.dropFirst(4)
        var kept = Set(days.suffix(recent))
        var lastOfMonth: [Substring: String] = [:]
        for day in days where day >= oldest { lastOfMonth[day.prefix(7)] = day }
        kept.formUnion(lastOfMonth.values)
        return days.filter { !kept.contains($0) }
    }

    /// No client shows in the name.
    public static func fileName(on day: String, isLocked: Bool) -> String { "Advocatra \(day).zip\(isLocked ? ".age" : "")" }
}

/// Where this phone puts backups by itself. It stays on the phone and is no part of a backup.
public struct BackupPlan: Codable, Sendable, Equatable {
    /// Finds the folder again.
    public var mark: Data
    public var folder: String
    /// False only for a folder in iCloud Drive, which is encrypted already (owner, 2026-12-29).
    public let isLocked: Bool
    /// Which recovery code locks the files. Nil when none does, or in a locked plan from before there was one.
    public private(set) var key: String?
    /// Days whose file was written here, oldest first. No other file is ever removed.
    public private(set) var days: [String] = []
    /// A digest of the records in the last one, to see whether there is something new.
    public private(set) var contents: String?
    /// Nil when each day has a file with everything: in a locked plan, and in one from before 2026-12-30.
    public var folders: ClientFolders?
    /// Readable client folders beside a locked backup, in a folder that the people of the firm share (owner, 2027-01-01).
    public var sharesWithFirm: Bool?
    /// What is in them.
    public var firm: ClientFolders?

    public init(mark: Data, folder: String, key: String?) {
        self.mark = mark
        self.folder = folder
        self.key = key
        isLocked = key != nil
    }

    /// The same folder, locked or not from now on. Files of the same kind keep their place in the 7 years.
    public func locked(with key: String?) -> BackupPlan {
        var plan = BackupPlan(mark: mark, folder: folder, key: key)
        if isLocked == plan.isLocked { plan.days = days }
        (plan.sharesWithFirm, plan.firm) = (sharesWithFirm, firm)
        return plan
    }

    public mutating func made(on day: String, contents: String?) {
        days = Set(days + [day]).sorted()
        self.contents = contents
    }

    public mutating func removed(_ day: String) { days.removeAll { $0 == day } }
}
