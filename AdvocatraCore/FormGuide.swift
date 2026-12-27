// SPDX-License-Identifier: AGPL-3.0-only

/// Something that a matter needs: a built-in form, or a paper made elsewhere.
public struct FormPaper: Sendable, Equatable, Identifiable {
    /// The id in `FormCatalog`, "f2848", or a name of its own.
    public let id: String
    public let name: String
    public let title: String

    public static func form(_ id: String) -> FormPaper {
        if id == AuthorizationForm.catalogId {
            return FormPaper(id: id, name: "Form 2848", title: "Power of Attorney and Declaration of Representative")
        }
        let form = FormCatalog.form(id)
        return FormPaper(id: id, name: form?.name ?? "", title: form?.title ?? "")
    }

    static let protestLetter = FormPaper(id: "protest-letter", name: "Formal protest", title: "A letter to Appeals, written by you")

    static func taxCourt(_ number: String, _ title: String) -> FormPaper {
        FormPaper(id: "tax-court-\(number)", name: "Tax Court Form \(number)", title: title)
    }
}

extension AuthorizationForm {
    /// Form 2848 has a screen of its own and is not in `FormCatalog`.
    public static let catalogId = "f2848"
}

/// At some stops, a yes or a no brings up a form.
public struct FormRule: Sendable, Equatable, Identifiable {
    public let id: String
    /// Nil for a rule that can matter at any stop.
    public let category: MatterCategory?
    public let stops: Set<String>
    public let only: TaxpayerType?
    /// Nil when the form is always needed at the stop.
    public let question: String?
    public let ifYes: [FormPaper]
    public let ifNo: [FormPaper]
    public let why: String
    public let source: String

    init(
        _ id: String, _ category: MatterCategory?, _ stops: Set<String>, only: TaxpayerType?, _ question: String?,
        yes: [FormPaper], no: [FormPaper] = [], why: String, source: String
    ) {
        self.id = id
        self.category = category
        self.stops = stops
        self.only = only
        self.question = question
        ifYes = yes
        ifNo = no
        self.why = why
        self.source = source
    }
}

/// Where one form stands. Only the practitioner says that it was sent, because
/// the app sends nothing.
public enum FormState: String, Codable, Sendable, CaseIterable {
    case needed
    case started
    case signed
    case sent
    case notNeeded = "not-needed"

    public var title: String {
        switch self {
        case .needed: "Needed"
        case .started: "Started"
        case .signed: "Signed"
        case .sent: "Sent"
        case .notNeeded: "Not needed"
        }
    }

    public var isOpen: Bool { self != .sent && self != .notNeeded }
}

public struct FormNeed: Sendable, Equatable, Identifiable {
    public let paper: FormPaper
    public let why: String
    public let source: String
    public let state: FormState
    public let draftId: String?
    public var id: String { paper.id }
}

/// Which forms one matter needs, from where it stands on its roadmap and what
/// the practitioner has answered. A fixed list of rules: it suggests, and the
/// practitioner decides.
public struct FormGuide: Sendable, Equatable {
    public let needs: [FormNeed]
    /// For the stop where the matter stands.
    public let questions: [FormRule]
    /// For any stop.
    public let anytime: [FormRule]
    public let unanswered: Int
    /// Forms that are not done.
    public let open: Int

    static func isKnown(_ paper: FormPaper) -> Bool {
        !paper.id.hasPrefix("f") || paper.id == AuthorizationForm.catalogId || FormCatalog.form(paper.id) != nil
    }
}

extension PracticeRecords {
    public func formGuide(matterId: String) -> FormGuide {
        guard let matter = matter(matterId), matter.status != .closed, let client = taxpayer(matter.taxpayerId) else {
            return FormGuide(needs: [], questions: [], anytime: [], unanswered: 0, open: 0)
        }
        let stops = Roadmap.stops(for: matter.category).map(\.id)
        let here = Roadmap.progress(of: matter).index
        let answers = matter.formAnswers ?? [:]
        let drafts = forms(matterId: matterId)
        let rules = FormGuide.rules.filter {
            ($0.category == nil || $0.category == matter.category) && ($0.only == nil || $0.only == client.type)
        }

        var needs: [FormNeed] = []
        for rule in rules {
            let papers: [FormPaper]
            if rule.question != nil {
                guard let answer = answers[rule.id] else { continue }
                papers = answer ? rule.ifYes : rule.ifNo
            } else if rule.category == nil {
                // The authorization: for every matter with the IRS, until one is on file.
                let onFile =
                    client.representationAuthorization?.onFile == true
                    || documents(taxpayerId: client.id).contains { $0.type == .authorization }
                papers = matter.category == .returnPreparation || onFile ? [] : rule.ifYes
            } else {
                // Who moves on without having begun it here has made it elsewhere.
                let isHere = rule.stops.contains(stops[here])
                papers = rule.ifYes.filter { paper in isHere || drafts.contains { $0.form == paper.id } }
            }
            for paper in papers where !needs.contains(where: { $0.id == paper.id }) {
                let draft = drafts.first { $0.form == paper.id }
                let marked = matter.formStates?[paper.id]
                needs.append(
                    FormNeed(
                        paper: paper, why: rule.why, source: rule.source,
                        state: marked ?? (draft == nil ? .needed : .started), draftId: draft?.id))
            }
        }
        let asked = rules.filter { $0.question != nil }
        let questions = asked.filter { $0.category != nil && $0.stops.contains(stops[here]) }
        return FormGuide(
            needs: needs, questions: questions, anytime: asked.filter { $0.category == nil },
            unanswered: questions.count { answers[$0.id] == nil }, open: needs.count { $0.state.isOpen })
    }

    /// Nil takes the answer back.
    public mutating func answer(_ rule: String, _ answer: Bool?, matterId: String) {
        guard let index = matters.firstIndex(where: { $0.id == matterId }) else { return }
        var answers = matters[index].formAnswers ?? [:]
        answers[rule] = answer
        matters[index].formAnswers = answers.isEmpty ? nil : answers
    }

    /// `needed` and `started` follow from the draft, so they are not kept.
    public mutating func mark(_ paper: String, _ state: FormState, matterId: String) {
        guard let index = matters.firstIndex(where: { $0.id == matterId }) else { return }
        var states = matters[index].formStates ?? [:]
        states[paper] = state == .needed || state == .started ? nil : state
        matters[index].formStates = states.isEmpty ? nil : states
    }
}
