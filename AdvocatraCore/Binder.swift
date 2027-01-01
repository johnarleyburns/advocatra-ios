// SPDX-License-Identifier: AGPL-3.0-only
//
// The rules behind the two kinds of binder, read on 2026-12-28:
// - 31 CFR 10.20(a)(1): a practitioner promptly submits what the IRS lawfully asks for, unless he believes in
//   good faith and on reasonable grounds that it is privileged.
// - 26 U.S.C. 7525(a): tax advice from an enrolled agent or other practitioner can be privileged, in noncriminal matters.
// So nothing marked as private is ever in a binder for an outsider, and the practitioner decides about the rest.
import Foundation

public struct BinderOptions: Sendable, Equatable {
    public enum Audience: Sendable, CaseIterable {
        /// The IRS, or anybody else.
        case outside
        /// Everything, for the practitioner.
        case ownFile
    }

    public var audience: Audience
    /// Nil is all of the client's matters.
    public var matterId: String?
    public var showsFullNumbers = false
    /// In the order of the binder. Chosen one by one, starting from `Binder.suggested`.
    public var documentIds: [String]?

    public init(audience: Audience, matterId: String?) {
        self.audience = audience
        self.matterId = matterId
    }
}

public struct BinderLine: Sendable, Equatable {
    public let title: String
    public let page: Int

    public init(title: String, page: Int) {
        self.title = title
        self.page = page
    }
}

/// The client's whole documentation, in the text form that `LetterRenderer` draws. The papers follow it.
public enum Binder {
    /// Oldest first. Only those of the matter when one is chosen, and nothing private for an outsider.
    public static func suggested(
        clientId: String, matterId: String?, audience: BinderOptions.Audience, in records: PracticeRecords
    ) -> [CaseDocument] {
        records.documents(taxpayerId: clientId).reversed().filter {
            (matterId == nil || $0.matterId == matterId) && (audience == .ownFile || !$0.isKeptPrivate)
        }
    }

    public static func documents(clientId: String, options: BinderOptions, in records: PracticeRecords) -> [CaseDocument] {
        guard let chosen = options.documentIds else {
            return suggested(clientId: clientId, matterId: options.matterId, audience: options.audience, in: records)
        }
        return records.documents(taxpayerId: clientId).reversed().filter {
            // Also when it was chosen for a binder of his own before.
            chosen.contains($0.id) && (options.audience == .ownFile || !$0.isKeptPrivate)
        }
    }

    private static func contacts(clientId: String, options: BinderOptions, in records: PracticeRecords) -> [Correspondence] {
        records.correspondence(taxpayerId: clientId).reversed().filter {
            (options.matterId == nil || $0.matterId == options.matterId) && (options.audience == .ownFile || !$0.isKeptPrivate)
        }
    }

    /// Oldest first.
    private static func concerns(_ clientId: String, _ options: BinderOptions, in records: PracticeRecords, isPrivate: Bool) -> [Concern] {
        records.concerns(taxpayerId: clientId, matterId: options.matterId).filter { $0.isPrivate == isPrivate }
            .sorted { ($0.raisedOn, $0.id) < ($1.raisedOn, $1.id) }
    }

    private static func about(_ concern: Concern, _ papers: [String]) -> String {
        var rows = ["# \(CaseDay.american(concern.raisedOn)), \(concern.title.prefix(1).lowercased())\(concern.title.dropFirst())"]
        rows.append(ActivityReport.plain(concern.text))
        for asked in concern.questions {
            rows += [ActivityReport.plain("Asked: \(asked.question)"), ActivityReport.plain("Answered: \(asked.answer)")]
        }
        rows += concern.kind.steps.compactMap { step in concern.day(of: step).map { "\(CaseDay.american($0)): \(step.title)" } }
        if let line = attached(concern.documentIds, papers) { rows.append(line) }
        if let day = concern.settledOn { rows.append(ActivityReport.plain("Settled \(CaseDay.american(day)): \(concern.outcome ?? "")")) }
        if concern.isPrivate { rows.append("Private") }
        return rows.joined(separator: "\n")
    }

    private static func attached(_ ids: [String], _ papers: [String]) -> String? {
        let numbers = ids.compactMap { papers.firstIndex(of: $0) }.map { $0 + 1 }.sorted()
        guard !numbers.isEmpty else { return nil }
        return "Attached: \(numbers.count == 1 ? "document" : "documents") \(numbers.map(String.init).joined(separator: ", "))"
    }

    /// What the practitioner should know is not in it.
    public static func leftOut(clientId: String, options: BinderOptions, in records: PracticeRecords) -> [String] {
        func count(_ number: Int, _ one: String, _ many: String) -> String? {
            number == 0 ? nil : "\(number) \(number == 1 ? one : many)"
        }
        let all = records.correspondence(taxpayerId: clientId)
        let here = all.filter { options.matterId == nil || $0.matterId == options.matterId }
        let isOutside = options.audience == .outside
        let papers = documents(clientId: clientId, options: options, in: records).map(\.id)
        let secret = records.documents(taxpayerId: clientId).filter {
            $0.isKeptPrivate && !papers.contains($0.id) && (options.matterId == nil || $0.matterId == options.matterId)
        }
        return [
            isOutside ? count(here.filter(\.isKeptPrivate).count, "private entry", "private entries") : nil,
            isOutside ? count(secret.count, "private document", "private documents") : nil,
            isOutside ? count(concerns(clientId, options, in: records, isPrivate: true).count, "private concern", "private concerns") : nil,
            count(all.count - here.count, "entry outside this matter", "entries outside this matter"),
        ].compactMap(\.self)
    }

    // MARK: The front page

    public static func front(
        clientId: String, options: BinderOptions, contents: [BinderLine], in records: PracticeRecords, on day: String
    ) -> String? {
        guard let client = records.taxpayer(clientId) else { return nil }
        let practice = records.practice
        var head = ["# Client binder", "Client: \(client.name)"]
        if client.isStudy { head.append("A study client: invented, for practice.") }
        if let matter = options.matterId.flatMap(records.matter) { head.append("Matter: \(matter.heading)") }
        head.append("Made on: \(CaseDay.american(day))")
        head.append(
            options.audience == .outside
                ? "Records selected from the practitioner's file. This is not the whole file."
                : "The practitioner's own file. It holds private entries. Do not send it out as it is.")
        let from = practice.firmName.isEmpty ? practice.name : practice.firmName
        return [
            from.isEmpty ? nil : from, head.joined(separator: "\n"),
            contents.isEmpty
                ? nil : (["# Contents"] + contents.map { "Page \($0.page): \(ActivityReport.plain($0.title))" }).joined(separator: "\n"),
        ].compactMap(\.self).joined(separator: "\n\n")
    }

    /// The page in front of a paper. The paper itself is never written on.
    public static func divider(_ number: Int, _ document: CaseDocument, in records: PracticeRecords, calendar: Calendar) -> String {
        var rows = ["# Document \(number)", ActivityReport.plain(document.description), "Kind: \(document.type.title)"]
        if let year = document.taxYear { rows.append("Tax year: \(year)") }
        if let matter = document.matterId.flatMap(records.matter) { rows.append("Matter: \(matter.heading)") }
        if let filed = moment(document.uploadedAt, calendar) { rows.append("Filed: \(filed)") }
        if document.isKeptPrivate { rows.append("Private") }
        return rows.joined(separator: "\n")
    }

    // MARK: The record

    public static func record(
        clientId: String, options: BinderOptions, in records: PracticeRecords, calendar: Calendar
    ) -> String? {
        guard let client = records.taxpayer(clientId) else { return nil }
        let isOwn = options.audience == .ownFile
        let matters = records.matters(taxpayerId: clientId).reversed().filter { options.matterId == nil || $0.id == options.matterId }
        let papers = documents(clientId: clientId, options: options, in: records).map(\.id)
        var parts = [about(client, options)]
        parts += matters.map { about($0, isOwn: isOwn) }

        let contacts = contacts(clientId: clientId, options: options, in: records)
        parts.append("# Calls, emails, letters and notes" + (contacts.isEmpty ? "\nNothing is recorded." : "\nOldest first."))
        for contact in contacts {
            var rows = ActivityReport.rows(of: contact)
            if let role = contact.role, let index = rows.firstIndex(where: { $0.hasPrefix("With: ") }) {
                rows[index] += " (\(role == .client ? "client" : role == .irs ? "IRS" : "neither client nor IRS"))"
            } else if let role = contact.role, contact.method != .note {
                rows.insert("With: \(role == .client ? "the client" : role == .irs ? "the IRS" : "someone else")", at: 1)
            }
            if options.matterId == nil, let matter = contact.matterId.flatMap(records.matter) {
                rows.insert("Matter: \(matter.heading)", at: rows.count > 1 && rows[1].hasPrefix("With: ") ? 2 : 1)
            }
            if let line = attached(contact.relatedDocumentIds, papers) { rows.append(line) }
            if let at = contact.recordedAt.flatMap({ moment($0, calendar) }) { rows.append("Written down: \(at)") }
            if let at = contact.changedAt.flatMap({ moment($0, calendar) }) { rows.append("Last changed: \(at)") }
            if contact.isKeptPrivate { rows.append("Private") }
            parts.append(rows.joined(separator: "\n"))
        }

        let looked = [false, true].flatMap { isPrivate in
            isPrivate && !isOwn ? [] : concerns(clientId, options, in: records, isPrivate: isPrivate)
        }.sorted { ($0.raisedOn, $0.id) < ($1.raisedOn, $1.id) }
        if !looked.isEmpty { parts += ["# Questions looked into"] + looked.map { about($0, papers) } }

        if isOwn {
            let ids = Set(matters.map(\.id))
            let tasks = records.tasks.filter { ids.contains($0.matterId) }.sorted { ($0.dueDate ?? "9999", $0.id) < ($1.dueDate ?? "9999", $1.id) }
            if !tasks.isEmpty {
                parts.append(
                    (["# Deadlines and tasks"]
                        + tasks.map { task in
                            ActivityReport.plain(
                                "\(task.dueDate.map(CaseDay.american) ?? "No date"): \(task.title)" + (task.status == .done ? " (done)" : ""))
                        }).joined(separator: "\n"))
            }
            let history = records.activity.filter { ids.contains($0.matterId) }.compactMap { entry in
                moment(entry.timestamp, calendar).map { "\($0): \(ActivityReport.plain(entry.description))" }
            }
            if !history.isEmpty { parts.append((["# History"] + history).joined(separator: "\n")) }
            if options.matterId == nil {
                let fees =
                    records.billing.engagements.filter { $0.taxpayerId == clientId }.map { "Agreed: \(ActivityReport.plain($0.description))" }
                    + records.billing.invoices.filter { $0.taxpayerId == clientId }.map { invoice in
                        "Invoice \(invoice.invoiceNumber), \(CaseDay.american(invoice.issueDate)): "
                            + Cents.text(invoice.lineItems.reduce(0) { $0 + $1.amountCents }) + (invoice.status == .void ? ", void" : "")
                    }
                if !fees.isEmpty { parts.append((["# Fees"] + fees).joined(separator: "\n")) }
            }
        }
        return parts.joined(separator: "\n\n")
    }

    private static func about(_ client: Taxpayer, _ options: BinderOptions) -> String {
        var rows = ["# Client", client.name]
        func number(_ text: String?, _ type: TaxpayerType, _ whose: String = "") {
            guard let number = text.flatMap({ TaxIdentifier($0, for: type) }) else { return }
            rows.append("\(whose)\(number.kind.rawValue): \(options.showsFullNumbers ? number.formatted : number.masked)")
        }
        number(client.taxpayerIdNumber, client.type)
        number(client.employerIdNumber, .business)
        if let spouse = client.spouse {
            rows.append("Spouse: \(spouse.name)")
            number(spouse.taxpayerIdNumber, .individual, "Spouse's ")
        }
        if options.audience == .ownFile {
            if let address = client.address, !address.isEmpty { rows.append(ActivityReport.plain("Address: \(address)")) }
            rows += client.phones.map { "Phone: \($0)" } + client.emails.map { "Email: \($0)" }
            if let check = client.identityCheck { rows.append(ActivityReport.plain("Identity checked \(check.summary)")) }
            if let notes = client.notes, !notes.isEmpty { rows.append(ActivityReport.plain("Notes: \(notes)")) }
        }
        return rows.joined(separator: "\n")
    }

    private static func about(_ matter: Matter, isOwn: Bool) -> String {
        var rows = ["# Matter: \(matter.heading)", "Kind: \(matter.category.title)", "Opened: \(CaseDay.american(matter.openedDate))"]
        if let docket = matter.taxCourtDetails?.docketNumber { rows.append("Docket: \(docket)") }
        if let closed = matter.closedDate { rows.append("Closed: \(CaseDay.american(closed))") }
        if isOwn {
            rows.append("Stands at: \(Roadmap.current(of: matter).title)")
            if let notes = matter.notes, !notes.isEmpty { rows.append(ActivityReport.plain("Notes: \(notes)")) }
        }
        return rows.joined(separator: "\n")
    }

    private static func moment(_ timestamp: String, _ calendar: Calendar) -> String? {
        guard let date = ISO8601DateFormatter().date(from: timestamp) else { return nil }
        let time = ClockTime.american(ClockTime.string(from: date, calendar: calendar)) ?? ""
        return "\(CaseDay.american(CaseDay.string(from: date, calendar: calendar))), \(time)"
    }

    // MARK: What is easy to overlook

    public static func gaps(clientId: String, in records: PracticeRecords) -> [String] {
        let contacts = records.correspondence(taxpayerId: clientId)
        let steps = Onboarding.steps(for: clientId, in: records).filter { !$0.isDone }.map(\.kind.rawValue)
        let nameless = contacts.reversed().filter { $0.role == .irs && $0.method.isTalk && ($0.party ?? "").tidied.isEmpty }
            .map { "Who you talked to at the IRS on \(CaseDay.american($0.date))" }
        let silent = records.matters(taxpayerId: clientId).filter { matter in
            matter.status != .closed && !contacts.contains { $0.matterId == matter.id }
        }.map { "Any call, email or note about \($0.heading)" }
        return steps + nameless + silent
    }
}

extension CorrespondenceMethod {
    var isTalk: Bool { self == .phone || self == .inPerson }
}
