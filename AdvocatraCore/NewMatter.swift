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
        if let stop = new.stop.flatMap({ Roadmap.stop($0, in: new.category) }) {
            move(matterId: id, to: stop, entryId: entryId, at: timestamp)
            // It starts here. What came before was not in the app.
            if let index = matters.firstIndex(where: { $0.id == id }) { matters[index].roadmapPassed = nil }
        }
    }

    /// Follows a way into another kind of matter: a new one for the same client and years. The old one
    /// stays open, or is closed. `entryIds` are three new ids for the history.
    public mutating func goOn(
        matterId: String, way: RoadmapWay, newId: String, closing: Bool, on day: String, entryIds: [String],
        at timestamp: String
    ) throws {
        guard entryIds.count == 3, let old = matter(matterId), Roadmap.stop(way.stop, in: way.category) != nil else {
            return
        }
        try open(
            NewMatter(category: way.category, years: TaxYears.text(old.taxYears), stop: way.stop), id: newId,
            clientId: old.taxpayerId, on: day, entryId: entryIds[0], at: timestamp, isJoint: old.isJoint == true)
        log("Goes on from \(old.heading)", type: "roadmap", newId, entryIds[1], timestamp)
        log("Goes on in \(way.category.title)", type: "roadmap", matterId, entryIds[2], timestamp)
        if closing { close(matterId: matterId, on: day, entryId: entryIds[2] + "-closed", at: timestamp) }
    }
}
