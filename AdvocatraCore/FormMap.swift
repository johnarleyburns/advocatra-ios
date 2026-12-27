// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// Where one entry of an official form goes and what it is called, as
/// `scripts/forms/build.py` read it from the blank.
public struct FormField: Codable, Sendable, Equatable, Identifiable {
    public enum Kind: String, Codable, Sendable { case text, check, choice }

    /// A page, counted from 0, and a box on it.
    public struct Place: Codable, Sendable, Equatable {
        public let page: Int
        public let box: FormBox

        public init(from decoder: Decoder) throws {
            let numbers = try decoder.singleValueContainer().decode([Double].self)
            guard numbers.count == 5 else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "not a place"))
            }
            page = Int(numbers[0])
            box = FormBox(x: numbers[1], y: numbers[2], width: numbers[3], height: numbers[4])
        }

        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode([Double(page), box.x, box.y, box.width, box.height])
        }
    }

    public let id: String
    public let label: String
    public let kind: Kind
    /// More than one when the form has copies of a page.
    public let boxes: [Place]
    /// The table that the entry is in.
    public let heading: String?
    /// Checks with the same number are a choice of one.
    public let group: Int?
    public let options: [String]?
    /// The most characters that the form allows.
    public let max: Int?
    /// One character in each of `max` compartments.
    public let comb: Bool?
    /// Room for more than one line.
    public let lines: Bool?
    /// Set against the right edge, as amounts are.
    public let right: Bool?
    /// What the blank already says in the box.
    public let printed: String?
    /// The fact, from `FormFacts`, that the app fills in.
    public let fill: String?
}

public struct FormMap: Codable, Sendable, Equatable {
    public let id: String
    public let revision: String
    public let pages: Int
    /// Of the blank that the positions belong to.
    public let sha256: String
    public let fields: [FormField]

    public static func read(_ data: Data) throws -> FormMap { try JSONDecoder().decode(FormMap.self, from: data) }

    /// The entries of a new draft: what the blank says, and what the app knows.
    public func prefilled(_ facts: FormFacts) -> [String: String] {
        var values: [String: String] = [:]
        for field in fields {
            guard var value = field.fill.flatMap({ facts[$0] }) ?? field.printed else { continue }
            // Compartments and short boxes hold a number without its dashes or slashes.
            if let max = field.max, field.comb == true || value.count > max { value.removeAll { "- ()/".contains($0) } }
            if field.lines != true { value = value.split(whereSeparator: \.isNewline).joined(separator: ", ") }
            values[field.id] = value
        }
        return values
    }

    /// Sets one entry. An empty one is removed, and choosing one of a group clears the others.
    public func set(_ id: String, _ value: String, in values: inout [String: String]) {
        guard let field = fields.first(where: { $0.id == id }) else { return }
        if let group = field.group, !value.isEmpty {
            for other in fields where other.group == group { values[other.id] = nil }
        }
        values[id] = value.isEmpty ? nil : value
    }
}

/// A form that is being filled in. It lives in the encrypted records, so it is
/// in the backup too.
public struct FormDraft: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var taxpayerId: String
    public var matterId: String?
    /// The id in `FormCatalog`.
    public var form: String
    /// Of the blank on which it was begun.
    public var revision: String
    public var values: [String: String]
    public var changedAt: String

    public init(
        id: String, taxpayerId: String, matterId: String?, form: String, revision: String, values: [String: String],
        changedAt: String
    ) {
        self.id = id
        self.taxpayerId = taxpayerId
        self.matterId = matterId
        self.form = form
        self.revision = revision
        self.values = values
        self.changedAt = changedAt
    }
}

extension PracticeRecords {
    /// The one changed last comes first.
    public func forms(taxpayerId: String) -> [FormDraft] { newest { $0.taxpayerId == taxpayerId } }
    public func forms(matterId: String) -> [FormDraft] { newest { $0.matterId == matterId } }
    public func form(_ id: String) -> FormDraft? { forms.first { $0.id == id } }

    private func newest(_ wanted: (FormDraft) -> Bool) -> [FormDraft] {
        forms.filter(wanted).sorted { ($0.changedAt, $0.id) > ($1.changedAt, $1.id) }
    }

    public mutating func save(_ draft: FormDraft) { forms.replaceOrAppend(draft) }
    public mutating func deleteForm(_ id: String) { forms.removeAll { $0.id == id } }
}
