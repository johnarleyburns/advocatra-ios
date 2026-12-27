// SPDX-License-Identifier: AGPL-3.0-only

/// A matter as it is typed in, which can be part of the way along its roadmap already.
public struct NewMatter: Sendable, Equatable {
    public var category: MatterCategory
    public var title: String
    /// "2021-2023, 2025"
    public var years: String
    /// Nil is the first stop.
    public var stop: String?

    public init(category: MatterCategory, title: String = "", years: String = "", stop: String? = nil) {
        self.category = category
        self.title = title
        self.years = years
        self.stop = stop
    }
}

extension PracticeRecords {
    public mutating func open(
        _ new: NewMatter, id: String, clientId: String, on day: String, entryId: String, at timestamp: String,
        docket: String? = nil, notes: String? = nil, isJoint: Bool = false
    ) throws {
        guard let years = TaxYears.parse(new.years) else {
            throw CaseValidationError.invalidField("Tax years", "write them like 2023 or 2021-2023")
        }
        save(
            try Matter(
                id: id, taxpayerId: clientId, category: new.category,
                matterType: new.title.isBlankText ? new.category.title : new.title.tidied, status: .open, taxYears: years,
                openedDate: day, notes: notes,
                taxCourtDetails: new.category == .taxCourt ? TaxCourtDetails(docketNumber: docket) : nil,
                isJoint: isJoint ? true : nil))
        if let stop = Roadmap.stops(for: new.category).first(where: { $0.id == new.stop }) {
            move(matterId: id, to: stop, entryId: entryId, at: timestamp)
        }
    }
}
