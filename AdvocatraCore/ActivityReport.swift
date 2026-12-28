// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// What happened in one matter, oldest first, in the text form that
/// `LetterRenderer` draws. It is made to be shared, so the matter's private
/// notes and the client's tax number are never in it.
public enum ActivityReport {
    public static func text(for matterId: String, in records: PracticeRecords, on day: String, calendar: Calendar) -> String? {
        guard let matter = records.matter(matterId), let client = records.taxpayer(matter.taxpayerId) else { return nil }
        let practice = records.practice
        let from = practice.firmName.isEmpty ? practice.name : practice.firmName

        var head = ["# Activity report", "Client: \(client.name)", "Matter: \(matter.heading)"]
        head.append("Opened: \(CaseDay.american(matter.openedDate))")
        if let closed = matter.closedDate { head.append("Closed: \(CaseDay.american(closed))") }
        head.append("Made on: \(CaseDay.american(day))")

        var events: [(day: String, text: String)] = records.correspondence(matterId: matterId).reversed()
            .filter { !$0.isKeptPrivate }.map { contact in
            (contact.date, rows(of: contact).joined(separator: "\n"))
        }
        for entry in records.activity where entry.matterId == matterId {
            // A moment in the record, and a day where the practitioner is.
            guard let date = ISO8601DateFormatter().date(from: entry.timestamp) else { continue }
            let day = CaseDay.string(from: date, calendar: calendar)
            events.append((day, "# \(CaseDay.american(day))\n\(plain(entry.description))"))
        }
        let ordered = events.enumerated().sorted { ($0.element.day, $0.offset) < ($1.element.day, $1.offset) }

        var parts = [head.joined(separator: "\n")] + ordered.map(\.element.text)
        if !from.isEmpty { parts.insert(from, at: 0) }
        if events.isEmpty { parts.append("Nothing is recorded yet.") }
        return parts.joined(separator: "\n\n")
    }

    /// Also what a binder says about it.
    static func rows(of contact: Correspondence) -> [String] {
        let when = [CaseDay.american(contact.date), contact.time.flatMap(ClockTime.american)].compactMap(\.self).joined(separator: ", ")
        var rows = ["# \(when), \(contact.title.prefix(1).lowercased())\(contact.title.dropFirst())"]
        if let party = contact.party, !party.isEmpty { rows.append(plain("With: \(party)")) }
        rows.append(plain(contact.summary))
        for asked in contact.asked { rows += [plain("Asked: \(asked.question)"), plain("Answered: \(asked.answer)")] }
        return rows
    }

    /// On one line, and never mistaken for a heading.
    static func plain(_ text: String) -> String {
        let line = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }.joined(separator: " ")
        return line.hasPrefix("# ") ? "#" + line.dropFirst(2) : line
    }
}
