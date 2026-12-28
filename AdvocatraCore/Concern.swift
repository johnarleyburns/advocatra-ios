// SPDX-License-Identifier: AGPL-3.0-only

/// Something about a client that has to be cleared up, and the duty behind it. The sections are of Circular 230
/// (31 CFR part 10), read on 2026-12-28; `docs/CIRCULAR-230.md` goes through all of them.
public enum ConcernKind: String, Codable, Sendable, CaseIterable {
    /// 10.34(d): what looks incorrect, inconsistent or incomplete has to be asked about.
    case question
    /// 10.21: the client is told promptly of an error or omission, and of its consequences.
    case mistake
    /// 10.20(a): what the IRS lawfully asks for is submitted promptly, unless it is privileged.
    case irsRequest = "irs-request"
    /// 10.28: the client's records go back promptly when the client asks.
    case recordsBack = "records-back"
    /// 10.29: no representation with a conflict, unless each client consents and confirms it in writing.
    case conflict

    public var title: String {
        switch self {
        case .question: "Something to clear up"
        case .mistake: "Error or omission"
        case .irsRequest: "The IRS asks for records"
        case .recordsBack: "Client wants records back"
        case .conflict: "Conflict of interest"
        }
    }

    public var about: String {
        switch self {
        case .question:
            "You may rely on what a client tells you, but not when it looks incorrect, inconsistent or incomplete. Then you have to ask."
        case .mistake:
            "When you know of an error, an omission or a return not filed, tell the client promptly, and what follows from it."
        case .irsRequest:
            "Submit promptly what the IRS lawfully asks for, unless you believe in good faith that it is privileged. If neither you nor the "
                + "client has it, say so promptly, and who may have it."
        case .recordsBack:
            "Return promptly the records a client needs for their taxes, also during a dispute about fees. You may keep copies."
        case .conflict:
            "You may only go on if you can still represent each client well, no law forbids it, and each one agrees after being told and "
                + "confirms it in writing."
        }
    }

    public var section: String {
        switch self {
        case .question: "10.34(d)"
        case .mistake: "10.21"
        case .irsRequest: "10.20(a)"
        case .recordsBack: "10.28(a)"
        case .conflict: "10.29(b)"
        }
    }

    public var steps: [ConcernStep] {
        switch self {
        case .question: [.asked, .answered]
        case .mistake: [.toldClient, .consequences]
        case .irsRequest: [.gathered, .privilege, .submitted]
        case .recordsBack: [.returned]
        case .conflict: [.able, .consented, .confirmed]
        }
    }
}

public enum ConcernStep: String, Codable, Sendable, CaseIterable {
    case asked, answered
    case toldClient = "told-client"
    case consequences
    case gathered, privilege, submitted
    case returned
    case able, consented, confirmed

    public var title: String {
        switch self {
        case .asked: "Asked the client"
        case .answered: "Got an answer"
        case .toldClient: "Told the client about it"
        case .consequences: "Explained the consequences"
        case .gathered: "Gathered it, or found out who has it"
        case .privilege: "Checked for anything privileged"
        case .submitted: "Submitted it, or told the IRS what is missing"
        case .returned: "Returned the records"
        case .able: "I can represent each client well, and no law forbids it"
        case .consented: "Told each client, and each agreed"
        case .confirmed: "Each confirmed it in writing"
        }
    }
}

/// What preparers are asked about most. The questions are a start: the practitioner changes them.
public enum ConcernTopic: String, Codable, Sendable, CaseIterable {
    case earnedIncomeCredit = "eitc"
    case childCredit = "child-credit"
    case education
    case headOfHousehold = "head-of-household"
    case business
    case car
    case cash
    case businessCredit = "business-credit"
    case gifts
    case income
    case digitalAssets = "digital-assets"
    case foreign
    case other

    public var title: String {
        switch self {
        case .earnedIncomeCredit: "Earned income credit"
        case .childCredit: "Child tax credit or other dependents"
        case .education: "American opportunity credit"
        case .headOfHousehold: "Head of household"
        case .business: "Business income and expenses"
        case .car: "Car and mileage"
        case .cash: "Cash or large transactions"
        case .businessCredit: "Business tax credits"
        case .gifts: "Charitable gifts"
        case .income: "Missing or different income"
        case .digitalAssets: "Digital assets"
        case .foreign: "Foreign accounts or income"
        case .other: "Something else"
        }
    }

    /// 26 CFR 1.6695-2(a): the credits and the status that come with Form 8867.
    public var needsForm8867: Bool {
        switch self {
        case .earnedIncomeCredit, .childCredit, .education, .headOfHousehold: true
        default: false
        }
    }

    /// The first four follow the examples of 26 CFR 1.6695-2(b)(3)(ii).
    public var questions: [String] {
        switch self {
        case .earnedIncomeCredit:
            [
                "How is each child related to you?", "Where did each child live during the year, and with whom?",
                "Can anybody else claim the child, such as a parent or grandparent?", "What shows this, such as school or medical records?",
                "Is all of your income in here, also from your own work?",
            ]
        case .childCredit:
            [
                "How is each child related to you?", "How many months did each child live with you?", "Who paid for the child's support?",
                "Can the other parent claim the child, and is there a Form 8332?",
            ]
        case .education:
            [
                "Do you have Form 1098-T?", "What was paid, when and by whom?", "Were there scholarships or grants?",
                "For which years was this credit claimed before?",
            ]
        case .headOfHousehold:
            [
                "Were you married on December 31? If so, when did you last live together?", "Who lived in the home, and for how long?",
                "Who paid the rent, utilities and food?", "What shows this?",
            ]
        case .business:
            [
                "Which records show the income and the expenses?", "Is there a separate bank account for the business?",
                "Which expenses are partly personal?", "Is there income without a Form 1099?", "Are there really no other expenses?",
            ]
        case .car:
            [
                "Is there a mileage log, and was it kept at the time?", "How many miles were for work, and how many in all?",
                "Is there another car for personal use?",
            ]
        case .cash:
            ["Where did the money come from?", "What was it for?", "Which papers show it, such as a contract, receipt or bank record?"]
        case .businessCredit:
            [
                "What did the business do that qualifies?", "Who worked out the amount, and how?", "Which records support it?",
                "Did somebody sell you this credit, and what is their fee based on?",
            ]
        case .gifts:
            ["Do you have a receipt or letter from each charity?", "Was something given back for it?", "How was the value of goods found?"]
        case .income:
            ["Which form or statement shows the other amount?", "Why is it different?", "Is there other income that is not in here?"]
        case .digitalAssets:
            ["Did you sell, trade, receive or spend any?", "Which records show the dates, cost and proceeds?"]
        case .foreign:
            ["Do you own or sign on any account abroad?", "What was the highest balance of all of them together?", "Was there income from abroad?"]
        case .other: []
        }
    }
}

public struct Concern: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var taxpayerId: String
    public var matterId: String?
    public var kind: ConcernKind
    public var topic: ConcernTopic?
    public var text: String
    public var raisedOn: String
    public var questions: [AskedQuestion]
    /// The day of each step that has been taken, by the step.
    public var steps: [String: String]
    public var documentIds: [String]
    public var outcome: String?
    public var settledOn: String?
    /// A concern is a thought about a client, so it stays in the office until the practitioner decides otherwise.
    public var isPrivate: Bool

    public init(
        id: String, taxpayerId: String, matterId: String?, kind: ConcernKind, topic: ConcernTopic? = nil, text: String, raisedOn: String,
        questions: [AskedQuestion] = [], steps: [String: String] = [:], documentIds: [String] = [], isPrivate: Bool = true
    ) {
        self.id = id
        self.taxpayerId = taxpayerId
        self.matterId = matterId
        self.kind = kind
        self.topic = topic
        self.text = text
        self.raisedOn = raisedOn
        self.questions = questions
        self.steps = steps
        self.documentIds = documentIds
        self.isPrivate = isPrivate
    }

    public var isOpen: Bool { settledOn == nil }
    public func day(of step: ConcernStep) -> String? { steps[step.rawValue] }
    public var missingSteps: [ConcernStep] { kind.steps.filter { steps[$0.rawValue] == nil } }
    /// "Something to clear up: Car and mileage"
    public var title: String { kind.title + (topic.map { ": \($0.title)" } ?? "") }
}

/// A look that was taken, and when.
public struct DutyMark: Codable, Sendable, Equatable, Identifiable {
    public enum Duty: String, Codable, Sendable {
        /// 10.29(a): no other client, former client or interest of one's own stands in the way.
        case noConflict = "no-conflict"
        /// 10.34(c): the penalties that are likely, and how disclosure could avoid them, were considered and explained.
        case penalties
        /// What no software can see. The year is our own reminder, for 10.36.
        case yearlyCheck = "yearly-check"
        /// 12 CFR 1016.4: the client got the firm's privacy notice.
        case privacyNotice = "privacy-notice"
    }

    public var id: String
    public var duty: Duty
    public var taxpayerId: String?
    public var matterId: String?
    public var day: String
}

extension PracticeRecords {
    public func concern(_ id: String) -> Concern? { concerns?.first { $0.id == id } }

    /// Open ones first, then the newest.
    public func concerns(taxpayerId: String, matterId: String? = nil) -> [Concern] {
        (concerns ?? []).filter { $0.taxpayerId == taxpayerId && (matterId == nil || $0.matterId == matterId) }.sorted {
            $0.isOpen != $1.isOpen ? $0.isOpen : ($0.raisedOn, $0.id) > ($1.raisedOn, $1.id)
        }
    }

    public func openConcerns() -> [Concern] { (concerns ?? []).filter { $0.isOpen && !isStudy($0.taxpayerId) } }

    public mutating func save(_ concern: Concern) {
        var all = concerns ?? []
        all.replaceOrAppend(concern)
        concerns = all
    }

    public mutating func deleteConcern(_ id: String) {
        dropConsentTask(of: id)
        concerns?.removeAll { $0.id == id }
    }

    /// Nil takes the step back. Consent to a conflict starts the 30 days for the paper, as a task with a date.
    public mutating func setStep(_ step: ConcernStep, of id: String, on day: String?, taskId: String) {
        guard var concern = concern(id) else { return }
        concern.steps[step.rawValue] = day
        save(concern)
        guard concern.kind == .conflict else { return }
        switch step {
        case .consented:
            dropConsentTask(of: id)
            guard let day, let due = Circular230.confirmBy(consent: day), let matterId = concern.matterId, concern.day(of: .confirmed) == nil,
                let task = try? CaseTask(
                    id: taskId, matterId: matterId, title: Circular230.consentTask, dueDate: due, status: .open, concernId: id)
            else { return }
            save(task)
        case .confirmed:
            for index in tasks.indices where tasks[index].concernId == id { tasks[index].status = day == nil ? .open : .done }
        default: break
        }
    }

    private mutating func dropConsentTask(of id: String) { tasks.removeAll { $0.concernId == id } }

    /// Says how it ended. What the rules require first has to be done, and the outcome written down.
    @discardableResult
    public mutating func settle(_ id: String, outcome: String, on day: String) -> Bool {
        guard var concern = concern(id), !outcome.tidied.isEmpty else { return false }
        // A question can answer itself. The other kinds are duties to somebody.
        guard concern.kind == .question || concern.missingSteps.isEmpty else { return false }
        concern.outcome = outcome
        concern.settledOn = day
        save(concern)
        return true
    }

    public mutating func reopenConcern(_ id: String) {
        guard var concern = concern(id) else { return }
        concern.settledOn = nil
        save(concern)
    }

    public func duty(_ duty: DutyMark.Duty, taxpayerId: String? = nil, matterId: String? = nil) -> DutyMark? {
        (duties ?? []).filter { $0.duty == duty && $0.taxpayerId == taxpayerId && $0.matterId == matterId }.max { $0.day < $1.day }
    }

    public mutating func mark(_ duty: DutyMark.Duty, taxpayerId: String?, matterId: String? = nil, on day: String, id: String) {
        duties = (duties ?? []) + [DutyMark(id: id, duty: duty, taxpayerId: taxpayerId, matterId: matterId, day: day)]
    }

    public mutating func unmark(_ duty: DutyMark.Duty, taxpayerId: String?, matterId: String? = nil) {
        duties?.removeAll { $0.duty == duty && $0.taxpayerId == taxpayerId && $0.matterId == matterId }
    }
}
