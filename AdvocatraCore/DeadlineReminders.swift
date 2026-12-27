// SPDX-License-Identifier: AGPL-3.0-only

/// One reminder for one day. The phone shows it while it is locked and keeps it
/// outside the app, so it says how many deadlines there are and never whose.
public struct DeadlineReminder: Sendable, Equatable {
    public var day: String
    public var text: String

    public init(day: String, text: String) {
        self.day = day
        self.text = text
    }
}

public enum DeadlineReminders {
    /// iOS holds 64 waiting notifications for an app, and the backup and continuing education need some of them.
    /// Later ones are added when the app is next opened.
    public static let limit = 48

    private static let leads: [(days: Int, text: String)] = [
        (0, "due today"), (1, "due tomorrow"), (7, "due in 7 days"),
    ]

    /// At most one reminder a day, soonest first, beginning with `first`.
    public static func plan(for records: PracticeRecords, from first: String) -> [DeadlineReminder] {
        let dueDays = records.openTasks().compactMap(\.dueDate)
        var days: [String: [Int]] = [:]
        for due in dueDays {
            for (index, lead) in leads.enumerated() {
                guard let day = CaseDay.adding(-lead.days, to: due), day >= first else { continue }
                days[day, default: leads.map { _ in 0 }][index] += 1
            }
        }
        return days.sorted { $0.key < $1.key }.prefix(limit).map { day, counts in
            let parts = zip(counts, leads).filter { $0.0 > 0 }.map { "\($0.0) \($0.1.text)" }
            return DeadlineReminder(day: day, text: parts.joined(separator: ", "))
        }
    }
}
