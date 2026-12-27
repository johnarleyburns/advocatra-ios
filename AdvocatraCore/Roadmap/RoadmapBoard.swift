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
    public let category: MatterCategory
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

extension PracticeRecords {
    /// Every real client: every line, with the stops where somebody stands.
    /// With `everyStop`, also the ones where nobody stands.
    public func roadmapBoard(waitingOn: Set<WaitingOn>? = nil, everyStop: Bool = false) -> RoadmapBoard {
        let open = matters.filter { $0.status != .closed && !isStudy($0.taxpayerId) }
        let busy = Set(open.map(\.taxpayerId))
        let shown = open.filter { waitingOn?.contains(Roadmap.current(of: $0).waitingOn) ?? true }
        return RoadmapBoard(
            lines: RoadmapLine.allCases.map { kind in
                RoadmapBoardLine(kind: kind, stations: stations(kind, of: shown, everyStop: everyStop))
            },
            withoutMatter: waitingOn == nil ? clients(matching: "").filter { !busy.contains($0.id) } : [])
    }

    /// One matter's way: the stops it was moved through, where it stands, and the usual way from there.
    /// With `everyStop`, all stops of its kind in the order of the list.
    public func roadmapJourney(matterId: String, everyStop: Bool = false) -> RoadmapBoard {
        guard let matter = matter(matterId) else { return RoadmapBoard(lines: [], withoutMatter: []) }
        let here = Roadmap.current(of: matter)
        let passed = Roadmap.passed(by: matter)
        let ahead = Roadmap.usualWay(from: here, in: matter.category).filter { !passed.contains($0) }
        var lines: [RoadmapBoardLine] = []
        for stop in everyStop ? Roadmap.stops(for: matter.category) : passed + [here] + ahead {
            let station = RoadmapStation(
                id: stop.id, stop: stop, category: matter.category, entries: stop == here ? entries([matter]) : [],
                isPassed: passed.contains(stop))
            if let last = lines.last, last.kind == stop.line {
                lines[lines.count - 1] = RoadmapBoardLine(kind: stop.line, stations: last.stations + [station])
            } else {
                lines.append(RoadmapBoardLine(kind: stop.line, stations: [station]))
            }
        }
        return RoadmapBoard(lines: lines, withoutMatter: [])
    }

    /// The stops of a line where somebody stands.
    private func stations(_ kind: RoadmapLine, of shown: [Matter], everyStop: Bool) -> [RoadmapStation] {
        MatterCategory.allCases.flatMap { category in
            let theirs = shown.filter { $0.category == category }
            return Roadmap.stops(for: category)
                .filter { $0.line == kind }
                .map { stop in
                    RoadmapStation(
                        id: "\(category.rawValue)/\(stop.id)", stop: stop, category: category,
                        entries: entries(theirs.filter { Roadmap.current(of: $0) == stop }), isPassed: false)
                }
                .filter { everyStop || !$0.entries.isEmpty }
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
