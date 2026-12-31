// SPDX-License-Identifier: AGPL-3.0-only

/// A policy as it was adopted. The PDF is what counts: it says what applied from that day on, whatever the texts become.
public struct FirmPolicy: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var kind: PolicyKind
    public var title: String
    public var fileRef: String
    public var adoptedOn: String
    /// The last time it was read and left as it is.
    public var reviewedOn: String?
    /// Safeguards that it names as not in place yet.
    public var missing: [String]?

    public init(
        id: String, kind: PolicyKind, title: String, fileRef: String, adoptedOn: String, reviewedOn: String? = nil, missing: [String]? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.fileRef = fileRef
        self.adoptedOn = adoptedOn
        self.reviewedOn = reviewedOn
        self.missing = missing
    }

    public var lastLook: String { max(adoptedOn, reviewedOn ?? "") }
}

/// The policies of the firm, and what has been filled in for them.
public struct PolicyBook: Codable, Sendable, Equatable {
    /// By the question itself, so that one answer serves every policy that asks for it.
    public var answers: [String: String]
    /// Safeguards that are really in place, by their words.
    public var done: Set<String>
    /// The owner's own wording, by the kind.
    public var texts: [String: String]
    public var adopted: [FirmPolicy]

    public init(answers: [String: String] = [:], done: Set<String> = [], texts: [String: String] = [:], adopted: [FirmPolicy] = []) {
        self.answers = answers
        self.done = done
        self.texts = texts
        self.adopted = adopted
    }

    /// As by itself, but the set in one order: the same records have to make the same file, or a backup is made for nothing.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(answers, forKey: .answers)
        try container.encode(done.sorted(), forKey: .done)
        try container.encode(texts, forKey: .texts)
        try container.encode(adopted, forKey: .adopted)
    }

    private func versions(_ kind: PolicyKind) -> [FirmPolicy] {
        adopted.enumerated().filter { $0.element.kind == kind }
            .sorted { ($0.element.adoptedOn, $0.offset) > ($1.element.adoptedOn, $1.offset) }.map(\.element)
    }

    public func current(_ kind: PolicyKind) -> FirmPolicy? { versions(kind).first }
    public func earlier(_ kind: PolicyKind) -> [FirmPolicy] { Array(versions(kind).dropFirst()) }
    public mutating func save(_ policy: FirmPolicy) { adopted.replaceOrAppend(policy) }
    public mutating func delete(_ id: String) { adopted.removeAll { $0.id == id } }

    public mutating func review(_ kind: PolicyKind, on day: String) {
        guard var policy = current(kind) else { return }
        policy.reviewedOn = day
        save(policy)
    }

    /// The IRS template asks for a review at least once a year (Publication 5708). We ask the same of the others.
    public func isDue(_ kind: PolicyKind, today: String) -> Bool {
        current(kind).flatMap { CaseDay.days(from: $0.lastLook, to: today) }.map { $0 > 365 } ?? false
    }
}

extension PracticeRecords {
    public mutating func adopt(_ policy: FirmPolicy) {
        var book = policies ?? PolicyBook()
        book.save(policy)
        policies = book
    }
}

// MARK: Filling in

extension PolicyKind {
    /// `{{firm}}` is filled in, `[[a question]]` is asked, and a line that begins with "+ " is a safeguard to confirm.
    private enum Piece: Equatable {
        case plain(String)
        case fact(String)
        case question(String)
    }

    public func template(_ book: PolicyBook) -> String { book.texts[rawValue] ?? starterText }

    private static func pieces(_ text: String) -> [Piece] {
        var found: [Piece] = []
        var rest = text[...]
        while true {
            let fact = rest.firstRange(of: "{{")
            let question = rest.firstRange(of: "[[")
            let isFact = fact.map { fact in question.map { fact.lowerBound < $0.lowerBound } ?? true } ?? false
            guard let open = isFact ? fact : question, let close = rest[open.upperBound...].firstRange(of: isFact ? "}}" : "]]") else { break }
            found.append(.plain(String(rest[..<open.lowerBound])))
            let inside = String(rest[open.upperBound..<close.lowerBound]).tidied
            found.append(isFact ? .fact(inside) : .question(inside))
            rest = rest[close.upperBound...]
        }
        return found + [.plain(String(rest))]
    }

    /// In the order of the text, each once.
    public func questions(_ book: PolicyBook) -> [String] {
        var found: [String] = []
        for case let .question(text) in Self.pieces(template(book)) where !found.contains(text) { found.append(text) }
        return found
    }

    public func safeguards(_ book: PolicyBook) -> [String] {
        template(book).split(separator: "\n").filter { $0.hasPrefix("+ ") }.map { String($0.dropFirst(2)) }
    }

    public func missing(_ book: PolicyBook) -> [String] { safeguards(book).filter { !book.done.contains($0) } }

    private func facts(_ practice: PracticeProfile, day: String) -> [(key: String, problem: String, value: String)] {
        [
            ("firm", "Your name is empty.", practice.firmName.isBlankText ? practice.name : practice.firmName),
            ("practitioner", "Your name is empty.", practice.name),
            ("address", "Your address is empty.", practice.address),
            ("phone", "Your phone number is empty.", practice.phone),
            ("email", "Your email address is empty.", practice.email),
            ("title", "", practice.designation.title.lowercased()),
            ("date", "", CaseDay.american(day)),
            (
                "app_lock", "",
                practice.appLockOff == true ? "Its own lock with Face ID or passcode is off." : "It also asks for Face ID or the passcode."
            ),
        ]
    }

    /// The policy with everything filled in. What is not in place is moved to a section that says so: a policy that
    /// promises what nobody does is worse than none.
    public func text(_ records: PracticeRecords, day: String) -> String {
        let book = records.policies ?? PolicyBook()
        let missing = missing(book)
        var lines: [String] = []
        for line in template(book).split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("+ ") {
                if !missing.contains(String(line.dropFirst(2))) { lines.append("- " + line.dropFirst(2)) }
            } else {
                lines.append(String(line))
            }
        }
        if !missing.isEmpty {
            lines += ["", "# Not in place yet", "These safeguards belong to this policy. The firm is still putting them in place:"]
            lines += missing.map { "- \($0)" }
        }
        let facts = facts(records.practice, day: day)
        return Self.pieces(lines.joined(separator: "\n")).map { piece in
            switch piece {
            case let .plain(text): text
            case let .fact(key): facts.first { $0.key == key }?.value ?? "{{\(key)}}"
            case let .question(text): book.answers[text].flatMap { $0.isBlankText ? nil : $0.tidied } ?? "[[\(text)]]"
            }
        }.joined()
    }

    /// What has to be put right before it can be adopted.
    public func problems(_ records: PracticeRecords) -> [String] {
        let book = records.policies ?? PolicyBook()
        let facts = facts(records.practice, day: "")
        var found: [String] = []
        for piece in Self.pieces(template(book)) {
            let problem: String? =
                switch piece {
                case .plain: nil
                case let .fact(key):
                    facts.first { $0.key == key }.map { $0.value.isBlankText && !$0.problem.isEmpty ? $0.problem : nil }
                        ?? "{{\(key)}} is not something Advocatra can fill in."
                case let .question(text): (book.answers[text] ?? "").isBlankText ? "Not answered: \(text)" : nil
                }
            if let problem, !found.contains(problem) { found.append(problem) }
        }
        return found
    }
}
