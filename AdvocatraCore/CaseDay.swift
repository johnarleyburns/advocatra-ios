// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// A calendar day without a time, kept as `YYYY-MM-DD`. A deadline is a day
/// where the practitioner is, not a moment, so days are compared as text and
/// never through UTC. Text in this form sorts by date.
public enum CaseDay {
    public static func string(from date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return text(parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Noon of that day, so that a change of clocks cannot move it.
    public static func date(from day: String, calendar: Calendar) -> Date? {
        guard let (year, month, number) = numbers(day) else { return nil }
        let parts = DateComponents(year: year, month: month, day: number, hour: 12)
        guard let date = calendar.date(from: parts), string(from: date, calendar: calendar) == day else { return nil }
        return date
    }

    public static func days(from start: String, to end: String) -> Int? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let first = date(from: start, calendar: calendar), let last = date(from: end, calendar: calendar)
        else { return nil }
        return Int((last.timeIntervalSince(first) / 86_400).rounded())
    }

    /// A typed MM/DD/YYYY, when there is such a day.
    public static func read(_ text: String) -> String? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map { $0.filter { $0 != " " } }
        guard parts.count == 3, parts[2].count == 4, parts[0].count <= 2, parts[1].count <= 2,
            let month = Int(parts[0]), let day = Int(parts[1]), let year = Int(parts[2]), month > 0, day > 0, year > 0
        else { return nil }
        func two(_ number: Int) -> String { number < 10 ? "0\(number)" : "\(number)" }
        let written = "\(parts[2])-\(two(month))-\(two(day))"
        // Adding nothing gives the same day back only when it exists.
        return adding(0, to: written) == written ? written : nil
    }

    public static func adding(_ count: Int, to day: String) -> String? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let start = date(from: day, calendar: calendar),
            let end = calendar.date(byAdding: .day, value: count, to: start)
        else { return nil }
        return string(from: end, calendar: calendar)
    }

    /// `MM/DD/YYYY`, as IRS forms want it.
    public static func american(_ day: String) -> String {
        guard let (year, month, number) = numbers(day) else { return day }
        return "\(two(month))/\(two(number))/\(year)"
    }

    private static func numbers(_ day: String) -> (Int, Int, Int)? {
        let parts = day.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.map(\.count) == [4, 2, 2],
            let year = Int(parts[0]), let month = Int(parts[1]), let number = Int(parts[2])
        else { return nil }
        return (year, month, number)
    }

    private static func text(_ year: Int, _ month: Int, _ day: Int) -> String {
        let digits = String(year)
        return String(repeating: "0", count: max(0, 4 - digits.count)) + digits + "-\(two(month))-\(two(day))"
    }

    private static func two(_ number: Int) -> String { number < 10 ? "0\(number)" : "\(number)" }
}

/// Open, and its day has passed. A task is not overdue on the day it is due.
public func isTaskOverdue(_ task: CaseTask, today: String) -> Bool {
    guard task.status == .open, let due = task.dueDate else { return false }
    return due < today
}
