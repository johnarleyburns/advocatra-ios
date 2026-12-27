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
    /// Forms that the guide says are needed and that are not done.
    public let openForms: Int
}

public struct RoadmapStation: Sendable, Equatable, Identifiable {
    public let id: String
    public let stop: RoadmapStop
    public let entries: [RoadmapEntry]
    /// The matter is past it. Only on the way of one matter.
    public let isPassed: Bool
}

public struct RoadmapBoardLine: Sendable, Equatable, Identifiable {
    public let kind: RoadmapLine
    public let stations: [RoadmapStation]
    /// A way can come back to a line it has left, so the first stop is part of the id.
    public var id: String { kind.id + "/" + (stations.first?.id ?? "") }
    public var count: Int { stations.reduce(0) { $0 + $1.entries.count } }
}

public struct RoadmapBoard: Sendable, Equatable {
    public let lines: [RoadmapBoardLine]
    /// Clients with no open matter, so that the map leaves nobody out.
    public let withoutMatter: [Taxpayer]
    public var count: Int { lines.reduce(0) { $0 + $1.count } }

    /// The lines in their order, side by side in columns of about the same height.
    public func columns(_ count: Int) -> [[RoadmapBoardLine]] {
        guard count > 1 else { return [lines] }
        // A heading, a stop and a client take about the same room.
        let heights = lines.map { 1 + $0.stations.count + $0.count }
        let total = heights.reduce(0, +)
        var columns = Array(repeating: [RoadmapBoardLine](), count: count)
        var above = 0
        for (line, height) in zip(lines, heights) {
            columns[min(count - 1, (2 * above + height) * count / (2 * total))].append(line)
            above += height
        }
        return columns
    }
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

extension PracticeRecords {
    /// Everyone: every line, with the stops where somebody stands.
    public func roadmapBoard(waitingOn: Set<WaitingOn>? = nil) -> RoadmapBoard {
        let open = matters.filter { $0.status != .closed }
        let busy = Set(open.map(\.taxpayerId))
        let shown = open.filter { waitingOn?.contains(Roadmap.current(of: $0).waitingOn) ?? true }
        return RoadmapBoard(
            lines: RoadmapLine.allCases.map { kind in
                RoadmapBoardLine(kind: kind, stations: stations(kind, of: shown))
            },
            withoutMatter: waitingOn == nil ? clients(matching: "").filter { !busy.contains($0.id) } : [])
    }

    /// One matter's whole way, in the order it is travelled, stops ahead included.
    public func roadmapJourney(matterId: String) -> RoadmapBoard {
        guard let matter = matter(matterId) else { return RoadmapBoard(lines: [], withoutMatter: []) }
        let here = Roadmap.progress(of: matter).index
        var lines: [RoadmapBoardLine] = []
        for (index, stop) in Roadmap.stops(for: matter.category).enumerated() {
            let kind = Roadmap.line(of: stop, in: matter.category)
            let station = RoadmapStation(
                id: stop.id, stop: stop, entries: index == here ? entries([matter]) : [], isPassed: index < here)
            if let last = lines.last, last.kind == kind {
                lines[lines.count - 1] = RoadmapBoardLine(kind: kind, stations: last.stations + [station])
            } else {
                lines.append(RoadmapBoardLine(kind: kind, stations: [station]))
            }
        }
        return RoadmapBoard(lines: lines, withoutMatter: [])
    }

    /// The stops of a line where somebody stands.
    private func stations(_ kind: RoadmapLine, of shown: [Matter]) -> [RoadmapStation] {
        MatterCategory.allCases.flatMap { category in
            let theirs = shown.filter { $0.category == category }
            return Roadmap.stops(for: category)
                .filter { Roadmap.line(of: $0, in: category) == kind }
                .map { stop in
                    RoadmapStation(
                        id: "\(category.rawValue)/\(stop.id)", stop: stop,
                        entries: entries(theirs.filter { Roadmap.current(of: $0) == stop }), isPassed: false)
                }
                .filter { !$0.entries.isEmpty }
        }
    }

    private func entries(_ matters: [Matter]) -> [RoadmapEntry] {
        matters.compactMap { matter in
            taxpayer(matter.taxpayerId).map {
                RoadmapEntry(
                    id: matter.id, clientId: $0.id, clientName: $0.name, heading: matter.heading,
                    nextDue: openTasks(matterId: matter.id).first?.dueDate,
                    openForms: formGuide(matterId: matter.id).open)
            }
        }.sorted { ($0.clientName.lowercased(), $0.heading, $0.id) < ($1.clientName.lowercased(), $1.heading, $1.id) }
    }
}
