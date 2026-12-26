// SPDX-License-Identifier: AGPL-3.0-only

/// The lines of the map: the six sections of the Taxpayer Advocate Service's
/// Taxpayer Roadmap (taxpayeradvocate.irs.gov/get-help/roadmap), one for work
/// that it has no section for, and the end.
public enum RoadmapLine: String, Sendable, CaseIterable, Identifiable {
    case preparation = "Return preparation"
    case processing = "Return processing"
    case exam = "Exam"
    case appeals = "Appeals"
    case litigation = "Litigation"
    case collection = "Collection"
    case other = "Other IRS matters"
    case done = "Done"

    public var id: String { rawValue }

    /// For places too narrow for the full name.
    public var shortTitle: String {
        switch self {
        case .preparation: "Prep"
        case .processing: "Filed"
        case .litigation: "Court"
        case .collection: "Collect"
        case .other: "Other"
        default: rawValue
        }
    }
}

public struct RoadmapEntry: Sendable, Equatable, Identifiable {
    /// The matter's id.
    public let id: String
    public let clientId: String
    public let clientName: String
    public let heading: String
    public let nextDue: String?
}

public struct RoadmapStation: Sendable, Equatable, Identifiable {
    public let id: String
    public let stop: RoadmapStop
    public let entries: [RoadmapEntry]
    /// Every matter shown on this line is past it.
    public let isPassed: Bool
}

public struct RoadmapBoardLine: Sendable, Equatable, Identifiable {
    public let kind: RoadmapLine
    public let stations: [RoadmapStation]
    public var id: String { kind.id }
    public var count: Int { stations.reduce(0) { $0 + $1.entries.count } }
}

public struct RoadmapBoard: Sendable, Equatable {
    public let lines: [RoadmapBoardLine]
    /// Clients with no open matter, so that the map leaves nobody out.
    public let withoutMatter: [Taxpayer]
    public var count: Int { lines.reduce(0) { $0 + $1.count } }
}

extension Roadmap {
    public static func progress(of matter: Matter) -> (index: Int, count: Int) {
        let stops = stops(for: matter.category)
        return (stops.firstIndex(of: current(of: matter)) ?? 0, stops.count)
    }

    public static func line(of stop: RoadmapStop, in category: MatterCategory) -> RoadmapLine {
        if stop.waitingOn == .nobody { return .done }
        switch category {
        case .returnPreparation: return ["filed", "processing", "letter"].contains(stop.id) ? .processing : .preparation
        case .examination: return .exam
        case .appeals: return .appeals
        case .collection: return .collection
        // The notice comes from Collection; the hearing is held by Appeals.
        case .cdp: return ["notice", "request"].contains(stop.id) ? .collection : .appeals
        case .taxCourt: return .litigation
        case .innocentSpouse: return stop.id == "appeals" ? .appeals : .other
        case .penalties, .employmentTax, .informationReporting, .other: return .other
        }
    }
}

extension VaultRecords {
    /// Everyone: every line, with the stops where somebody stands.
    public func roadmapBoard(waitingOn: Set<WaitingOn>? = nil) -> RoadmapBoard {
        let open = matters.filter { $0.status != .closed }
        let busy = Set(open.map(\.taxpayerId))
        let shown = open.filter { waitingOn?.contains(Roadmap.current(of: $0).waitingOn) ?? true }
        return RoadmapBoard(
            lines: RoadmapLine.allCases.map { kind in
                RoadmapBoardLine(kind: kind, stations: stations(kind, of: shown).filter { !$0.entries.isEmpty })
            },
            withoutMatter: waitingOn == nil ? clients(matching: "").filter { !busy.contains($0.id) } : [])
    }

    /// One client: the whole way of each open matter, stops ahead included.
    public func roadmapBoard(taxpayerId: String) -> RoadmapBoard {
        let open = matters(taxpayerId: taxpayerId).filter { $0.status != .closed }
        return RoadmapBoard(
            lines: RoadmapLine.allCases.map { RoadmapBoardLine(kind: $0, stations: stations($0, of: open)) }
                .filter { !$0.stations.isEmpty },
            withoutMatter: [])
    }

    private func stations(_ kind: RoadmapLine, of shown: [Matter]) -> [RoadmapStation] {
        if kind == .done {
            guard let any = shown.first, let end = Roadmap.stops(for: any.category).last else { return [] }
            let there = shown.filter { Roadmap.current(of: $0).waitingOn == .nobody }
            return [RoadmapStation(id: "done", stop: end, entries: entries(there), isPassed: false)]
        }
        return MatterCategory.allCases.flatMap { category -> [RoadmapStation] in
            let theirs = shown.filter { $0.category == category }
            guard let slowest = theirs.map({ Roadmap.progress(of: $0).index }).min() else { return [] }
            return Roadmap.stops(for: category).enumerated()
                .filter { Roadmap.line(of: $0.element, in: category) == kind }
                .map { index, stop in
                    RoadmapStation(
                        id: "\(category.rawValue)/\(stop.id)", stop: stop,
                        entries: entries(theirs.filter { Roadmap.current(of: $0) == stop }), isPassed: index < slowest)
                }
        }
    }

    private func entries(_ matters: [Matter]) -> [RoadmapEntry] {
        matters.compactMap { matter in
            taxpayer(matter.taxpayerId).map {
                RoadmapEntry(
                    id: matter.id, clientId: $0.id, clientName: $0.name, heading: matter.heading,
                    nextDue: openTasks(matterId: matter.id).first?.dueDate)
            }
        }.sorted { ($0.clientName.lowercased(), $0.heading, $0.id) < ($1.clientName.lowercased(), $1.heading, $1.id) }
    }
}
