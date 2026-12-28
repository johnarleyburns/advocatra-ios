// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// A time of day where the practitioner is, kept as `HH:mm`.
public enum ClockTime {
    public static func string(from date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        func two(_ number: Int) -> String { number < 10 ? "0\(number)" : "\(number)" }
        return "\(two(parts.hour ?? 0)):\(two(parts.minute ?? 0))"
    }

    /// The day with this time, for a date picker.
    public static func date(day: String, time: String?, calendar: Calendar) -> Date? {
        guard let noon = CaseDay.date(from: day, calendar: calendar) else { return nil }
        guard let time, let (hour, minute) = numbers(time) else { return noon }
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: noon)
    }

    /// "3:05 PM"
    public static func american(_ time: String) -> String? {
        guard let (hour, minute) = numbers(time) else { return nil }
        return "\(hour % 12 == 0 ? 12 : hour % 12):\(minute < 10 ? "0" : "")\(minute) \(hour < 12 ? "AM" : "PM")"
    }

    private static func numbers(_ time: String) -> (Int, Int)? {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { return nil }
        return (parts[0], parts[1])
    }
}
