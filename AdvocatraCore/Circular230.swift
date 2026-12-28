// SPDX-License-Identifier: AGPL-3.0-only
//
// What the records themselves say about the duties of Treasury Department Circular No. 230 (31 CFR part 10,
// Rev. 6-2014, with the amendments of 2019 and 2020 in the eCFR). Read on 2026-12-28. The amendments proposed in
// REG-116610-20 (89 FR 104915) were not final then. `docs/CIRCULAR-230.md` says for every section what is checked,
// what is only asked, and what cannot be seen from here.
import Foundation

public struct Finding: Sendable, Equatable, Identifiable {
    /// What it takes to make it go away.
    public enum Remedy: Sendable, Equatable {
        case letter, conflictCheck, concern, matter, form8867, penalties, agreement, details, education, yearlyCheck, policies, privacyNotice
    }

    public let section: String
    public let title: String
    /// Why it matters, in plain words.
    public let about: String
    public let remedy: Remedy
    public var isUrgent = false
    public var taxpayerId: String?
    public var matterId: String?
    public var concernId: String?
    public var due: String?
    public var id: String { [section, title, taxpayerId ?? "", matterId ?? "", concernId ?? ""].joined(separator: "|") }
}

public enum Circular230 {
    public static let source = "https://www.irs.gov/pub/irs-pdf/pcir230.pdf"
    static let consentTask = "Get the consent to the conflict confirmed in writing"
    /// Our own measure. 10.23 forbids unreasonable delay and names no number of days.
    static let stillDays = 30

    /// 10.29(b)(3): "in no event later than 30 days" after the consent.
    public static func confirmBy(consent day: String) -> String? { CaseDay.adding(30, to: day) }

    /// What only the practitioner knows, for the yearly check.
    public static let yearlyQuestions: [(section: String, text: String)] = [
        ("10.51(a)(6)", "My own tax returns are filed, and I evade no tax."),
        ("10.31", "No refund check or direct deposit of a client goes into an account of mine or my firm."),
        ("10.26", "I do not act as a notary in matters in which I represent or have an interest."),
        ("10.24", "Nobody who is suspended or disbarred from practice helps me, and I help none of them."),
        ("10.25", "If I or somebody in my firm worked for the government, the limits on such matters are kept."),
        ("10.30", "My website, cards and ads are true, and I keep copies of mailings for 36 months, with whom they went to."),
        ("10.35", "I take only work I am competent for, or learn or consult first."),
        ("10.36", "Whoever works with me knows these rules, and I check that they follow them."),
        ("10.37", "My written advice rests on facts I looked into, and never on the chance that nobody audits it."),
        ("10.51(a)(15)", "I disclose and use tax return information only as the law allows."),
    ]

    // MARK: Findings

    /// Of the whole practice, urgent ones first. Study clients are not part of it.
    public static func findings(in records: PracticeRecords, today: String) -> [Finding] {
        let clients = records.clients(matching: "")
        guard !clients.isEmpty else { return [] }
        return sorted(practice(records, today) + clients.flatMap { client($0, records, today) })
    }

    public static func findings(clientId: String, in records: PracticeRecords, today: String) -> [Finding] {
        records.taxpayer(clientId).map { sorted(client($0, records, today)) } ?? []
    }

    private static func sorted(_ findings: [Finding]) -> [Finding] {
        findings.enumerated().sorted {
            let (a, b) = ($0.element, $1.element)
            if a.isUrgent != b.isUrgent { return a.isUrgent }
            return (a.due ?? "9999", $0.offset) < (b.due ?? "9999", $1.offset)
        }.map(\.element)
    }

    private static func practice(_ records: PracticeRecords, _ today: String) -> [Finding] {
        var found: [Finding] = []
        let profile = records.practice
        if profile.ptin.tidied.isEmpty, records.matters.contains(where: { $0.category == .returnPreparation && $0.status != .closed }) {
            found.append(
                Finding(
                    section: "10.8(a)", title: "Your PTIN is not entered", about: "Whoever prepares returns for pay must have a current PTIN.",
                    remedy: .details, isUrgent: true))
        }
        if let status = records.education?.status(today: today), status.standing != .current {
            found.append(
                Finding(
                    section: "10.6", title: status.headline, about: "Without it, your enrollment or your PTIN lapses.", remedy: .education,
                    isUrgent: status.standing == .behind, due: status.next?.due))
        }
        let words = [profile.firmName, profile.letterTemplate ?? ""] + records.billing.services.map(\.name)
        if profile.designation == .enrolledAgent, words.contains(where: { $0.lowercased().contains("certified") }) {
            found.append(
                Finding(
                    section: "10.30(a)(1)", title: "\u{201C}Certified\u{201D} is in your firm name, letter or services",
                    about: "Enrolled agents may not use the word for themselves. \u{201C}Enrolled to practice before the Internal Revenue "
                        + "Service\u{201D} is fine.", remedy: .details))
        }
        found += policies(records, today)
        let checked = records.duty(.yearlyCheck).flatMap { CaseDay.days(from: $0.day, to: today) }
        if checked.map({ $0 > 365 }) ?? true {
            found.append(
                Finding(
                    section: "10.36", title: "Go through what only you can know",
                    about: "Once a year is our suggestion: refunds, notary work, advertising, your own returns and the rest.",
                    remedy: .yearlyCheck))
        }
        return found
    }

    /// The written policies: those that are missing, not lived up to, or not looked at for a year.
    private static func policies(_ records: PracticeRecords, _ today: String) -> [Finding] {
        let book = records.policies ?? PolicyBook()
        var found: [Finding] = []
        var absent: [PolicyKind] = []
        for kind in PolicyKind.allCases where kind.isExpected(of: records.practice.designation) {
            guard let policy = book.current(kind) else {
                if kind == .wisp {
                    found.append(
                        Finding(
                            section: kind.basis, title: "No policy on file: \(kind.title)", about: kind.about, remedy: .policies, isUrgent: true))
                } else {
                    absent.append(kind)
                }
                continue
            }
            let missing = policy.missing?.count ?? 0
            if missing > 0 {
                let name = kind == .wisp ? "your security plan" : kind.title
                found.append(
                    Finding(
                        section: kind == .wisp ? "16 CFR 314.4(c)" : kind.basis,
                        title: "\(missing == 1 ? "1 safeguard" : "\(missing) safeguards") of \(name) \(missing == 1 ? "is" : "are") not in place yet",
                        about: "The plan says so openly. Put it in place, then adopt the plan again.", remedy: .policies))
            }
            if book.isDue(kind, today: today) {
                found.append(
                    Finding(
                        section: kind == .wisp ? "16 CFR 314.4(g)" : kind.basis, title: "Review \(kind.title)",
                        about: "Last looked at more than a year ago. Read it, and adopt it again if something has changed.", remedy: .policies))
            }
        }
        // One line for all of them, so that they do not hide what concerns a client.
        if let first = absent.first {
            found.append(
                Finding(
                    section: absent.count == 1 ? first.basis : "Circular 230, 10.36",
                    title: absent.count == 1 ? "No policy on file: \(first.title)" : "\(absent.count) policies are not on file",
                    about: absent.count == 1 ? first.about : absent.map(\.title).joined(separator: ", "), remedy: .policies))
        }
        return found
    }

    private static func client(_ client: Taxpayer, _ records: PracticeRecords, _ today: String) -> [Finding] {
        let matters = records.matters(taxpayerId: client.id).filter { $0.status != .closed }
        let concerns = records.concerns(taxpayerId: client.id)
        var found = concerns.filter(\.isOpen).map { open($0, records, today) }

        if !matters.isEmpty {
            if !records.documents(taxpayerId: client.id).contains(where: { $0.type == .engagementLetter }) {
                found.append(
                    Finding(
                        section: "10.33(a)(1)", title: "No signed engagement letter",
                        about: "A best practice, not a duty: be clear with the client about the terms of the work.", remedy: .letter,
                        taxpayerId: client.id))
            }
            if records.duty(.noConflict, taxpayerId: client.id) == nil, !concerns.contains(where: { $0.kind == .conflict }) {
                found.append(
                    Finding(
                        section: "10.29(a)", title: "No conflict check on file",
                        about: "Look at your other clients, former clients and your own interests before you represent somebody.",
                        remedy: .conflictCheck, taxpayerId: client.id))
            } else if let both = matters.first(where: { actsForBoth($0, client, records) }),
                !concerns.contains(where: { $0.kind == .conflict }) {
                found.append(
                    Finding(
                        section: "10.29(a)", title: "You act for both spouses in \(both.heading)",
                        about: "Their interests can come apart, such as over who owes the tax. Write down how you looked at it.",
                        remedy: .conflictCheck, taxpayerId: client.id, matterId: both.id))
            }
        }
        if !matters.isEmpty, records.practice.designation == .enrolledAgent, records.policies?.current(.privacy) != nil,
            records.duty(.privacyNotice, taxpayerId: client.id) == nil {
            found.append(
                Finding(
                    section: "12 CFR 1016.4", title: "Privacy notice not given yet",
                    about: "Clients get it no later than when they become clients.", remedy: .privacyNotice, taxpayerId: client.id))
        }
        for matter in matters { found += self.matter(matter, client, records, today) }
        for agreement in records.billing.engagements where agreement.taxpayerId == client.id && agreement.status == .active {
            let words = ([agreement.description] + agreement.services).joined(separator: " ").lowercased()
            if words.contains("%") || words.contains("percent") || words.contains("contingen") {
                found.append(
                    Finding(
                        section: "10.27(b)", title: "A fee that may depend on the result: \(agreement.description)",
                        about: "Contingent fees are only allowed in some cases, such as an IRS examination of an original return, some claims about "
                            + "interest or penalties, and court cases.", remedy: .agreement, taxpayerId: client.id))
            }
        }
        return found
    }

    private static func actsForBoth(_ matter: Matter, _ client: Taxpayer, _ records: PracticeRecords) -> Bool {
        guard matter.category != .returnPreparation else { return false }
        if matter.isJoint == true { return true }
        guard matter.category == .innocentSpouse, let spouse = client.spouse?.name.tidied.lowercased() else { return false }
        return records.clients(matching: "").contains { $0.id != client.id && $0.name.tidied.lowercased() == spouse }
    }

    private static func open(_ concern: Concern, _ records: PracticeRecords, _ today: String) -> Finding {
        let matter = concern.matterId.flatMap(records.matter)
        var finding = Finding(
            section: concern.kind.section, title: concern.title, about: concern.kind.about, remedy: .concern, taxpayerId: concern.taxpayerId,
            matterId: concern.matterId, concernId: concern.id)
        switch concern.kind {
        case .question:
            // Before the return leaves, not after.
            finding.isUrgent = matter.map(isAboutToBeFiled) ?? false
        case .conflict:
            finding.due = concern.day(of: .confirmed) == nil ? concern.day(of: .consented).flatMap(confirmBy) : nil
            finding.isUrgent = !concern.missingSteps.isEmpty
        case .mistake, .irsRequest, .recordsBack:
            // All three say "promptly".
            finding.isUrgent = !concern.missingSteps.isEmpty
        }
        return finding
    }

    private static func isAboutToBeFiled(_ matter: Matter) -> Bool {
        matter.category == .returnPreparation && ["review", "signature", "ready"].contains(Roadmap.current(of: matter).id)
    }

    private static func matter(_ matter: Matter, _ client: Taxpayer, _ records: PracticeRecords, _ today: String) -> [Finding] {
        var found: [Finding] = []
        if isAboutToBeFiled(matter), records.duty(.penalties, taxpayerId: client.id, matterId: matter.id) == nil {
            found.append(
                Finding(
                    section: "10.34(c)", title: "Penalties for \(matter.heading)",
                    about: "Tell the client of penalties that are reasonably likely for a position on the return, and how disclosing it could avoid "
                        + "them. If none is likely, note that you looked.", remedy: .penalties, taxpayerId: client.id, matterId: matter.id))
        }
        // The credits and the status show in what was asked about.
        let credits = records.concerns(taxpayerId: client.id, matterId: matter.id).contains { $0.topic?.needsForm8867 == true }
        let has8867 =
            records.forms.contains { $0.form == "f8867" && $0.taxpayerId == client.id && $0.matterId == matter.id }
            || records.documents(matterId: matter.id).contains { $0.description.contains("8867") }
        if matter.category == .returnPreparation, credits, !has8867 {
            found.append(
                Finding(
                    section: "26 CFR 1.6695-2(b)", title: "Form 8867 for \(matter.heading)",
                    about: "Paid preparers complete it for these credits and for head of household, write down what they asked and were told, and "
                        + "keep it all for three years.", remedy: .form8867, taxpayerId: client.id, matterId: matter.id))
        }
        if let late = records.openTasks(matterId: matter.id).first(where: { isTaskOverdue($0, today: today) }) {
            found.append(
                Finding(
                    section: "10.23", title: "Overdue: \(late.title)", about: "Do not delay a matter before the IRS without good reason.",
                    remedy: .matter, isUrgent: true, taxpayerId: client.id, matterId: matter.id, due: late.dueDate))
        } else if matter.category != .returnPreparation, Roadmap.current(of: matter).waitingOn == .me,
            let days = CaseDay.days(from: lastMove(matter, records), to: today), days > stillDays {
            found.append(
                Finding(
                    section: "10.23", title: "Nothing recorded for \(days) days in \(matter.heading)",
                    about: "It waits on you. Do not delay a matter before the IRS without good reason.", remedy: .matter, taxpayerId: client.id,
                    matterId: matter.id))
        }
        return found
    }

    private static func lastMove(_ matter: Matter, _ records: PracticeRecords) -> String {
        ([matter.openedDate] + records.correspondence(matterId: matter.id).map(\.date)
            + records.activity(matterId: matter.id).map { String($0.timestamp.prefix(10)) }
            + records.documents(matterId: matter.id).map { String($0.uploadedAt.prefix(10)) }).max() ?? matter.openedDate
    }

    // MARK: Keeping

    public enum Keep: Sendable, Equatable {
        case whileOpen
        case day(String)
    }

    /// 10.29(c): written consents are kept for at least 36 months after the representation has ended.
    public static func keepUntil(clientId: String, in records: PracticeRecords) -> Keep? {
        guard records.concerns(taxpayerId: clientId).contains(where: { $0.kind == .conflict }) else { return nil }
        let matters = records.matters(taxpayerId: clientId)
        guard matters.allSatisfy({ $0.status == .closed }), let last = matters.compactMap(\.closedDate).max(), let year = Int(last.prefix(4))
        else { return .whileOpen }
        return .day("\(year + 3)" + last.dropFirst(4))
    }
}
