// SPDX-License-Identifier: AGPL-3.0-only

/// Who has to act next.
public enum WaitingOn: String, Sendable, Equatable {
    case me = "You"
    case client = "Client"
    case irs = "IRS"
    case court = "Court"
    case nobody = "Nobody"
}

/// What happens at a stop, as in the key of the IRS map.
public enum RoadmapStopKind: Sendable, Equatable {
    case process
    /// A letter or notice comes here.
    case notice
    /// The way forks.
    case decision
    case end
}

/// One stop on a matter's roadmap. The id is stored in the records and never
/// changes; the title may.
public struct RoadmapStop: Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let waitingOn: WaitingOn
    public let kind: RoadmapStopKind
    public let line: RoadmapLine
    /// Notices, letters and forms that the IRS shows at this stop.
    public let letters: [String]
    /// What it means, in a sentence or two.
    public let about: String
    /// The IRS's own page about it.
    public let source: String
    /// What the stop is called on the IRS map. Empty for a stop of our own.
    let onMap: [String]
    /// Label and target. The usual way comes first. Empty means the next stop in the list.
    let ways: [(label: String, target: String)]

    init(
        _ id: String, _ title: String, _ waitingOn: WaitingOn, _ line: RoadmapLine, _ kind: RoadmapStopKind,
        letters: [String] = [], map: [String] = [], page: String? = nil, _ about: String,
        ways: KeyValuePairs<String, String> = [:]
    ) {
        self.id = id
        self.title = title
        self.waitingOn = waitingOn
        self.line = line
        self.kind = kind
        self.letters = letters
        self.about = about
        source = page.map { "https://www.taxpayeradvocate.irs.gov/notices/\($0)/" } ?? Roadmap.publication
        onMap = map
        self.ways = ways.map { ($0.key, $0.value) }
    }

    /// An ordinary step in the process.
    init(
        _ id: String, _ title: String, _ waitingOn: WaitingOn, _ line: RoadmapLine, letters: [String] = [],
        map: [String] = [], page: String? = nil, _ about: String, ways: KeyValuePairs<String, String> = [:]
    ) {
        self.init(id, title, waitingOn, line, .process, letters: letters, map: map, page: page, about, ways: ways)
    }

    public static func == (left: Self, right: Self) -> Bool { left.id == right.id && left.title == right.title }
}

/// A way on from a stop. It can lead to another kind of matter.
public struct RoadmapWay: Sendable, Equatable, Identifiable {
    public let label: String
    public let category: MatterCategory
    public let stop: String
    public var id: String { label }
}

/// A stop in one kind of matter. Different kinds can use the same id.
public struct RoadmapPlace: Sendable, Equatable, Identifiable {
    public let category: MatterCategory
    public let stop: RoadmapStop
    public var id: String { "\(category.rawValue)/\(stop.id)" }

    public init(category: MatterCategory, stop: RoadmapStop) {
        self.category = category
        self.stop = stop
    }

    /// Going straight there.
    public var way: RoadmapWay { RoadmapWay(label: stop.title, category: category, stop: stop.id) }
}

/// Where a matter can stand. The stops, their letters and the ways between them
/// follow the Taxpayer Advocate Service's Taxpayer Roadmap, IRS Publication 5341
/// (Rev. 3-2025), and its online version. `Publication5341Tests` checks that
/// nothing on that map is missing, and docs/ROADMAP.md is the audit.
///
/// It is a tracker, not advice. A matter may skip stops or go back, and no stop
/// carries a deadline: the practitioner enters those from the letter in hand.
public enum Roadmap {
    public static let publication = "https://www.irs.gov/pub/irs-pdf/p5341.pdf"

    public static func stops(for category: MatterCategory) -> [RoadmapStop] {
        switch category {
        case .returnPreparation: returnPreparation
        case .examination: examination
        case .appeals: appeals
        case .collection: collection
        case .cdp: cdp
        case .penalties: penalties
        case .innocentSpouse: innocentSpouse
        case .employmentTax: employmentTax
        case .informationReporting: informationReporting
        case .taxCourt: taxCourt
        case .other: other
        }
    }

    public static func stop(_ id: String, in category: MatterCategory) -> RoadmapStop? {
        stops(for: category).first { $0.id == id }
    }

    public static func current(of matter: Matter) -> RoadmapStop {
        matter.roadmapStop.flatMap { stop($0, in: matter.category) } ?? stops(for: matter.category)[0]
    }

    /// The stops behind the matter, oldest first, as far as it was moved in the app.
    public static func passed(by matter: Matter) -> [RoadmapStop] {
        (matter.roadmapPassed ?? []).compactMap { stop($0, in: matter.category) }
    }

    public static func ways(from stop: RoadmapStop, in category: MatterCategory) -> [RoadmapWay] {
        if stop.ways.isEmpty {
            let stops = stops(for: category)
            guard let here = stops.firstIndex(of: stop), here + 1 < stops.count else { return [] }
            return [RoadmapWay(label: "Next", category: category, stop: stops[here + 1].id)]
        }
        return stop.ways.map { way in
            let parts = way.target.split(separator: "/").map(String.init)
            let other = parts.count == 2 ? MatterCategory(rawValue: parts[0]) : nil
            return RoadmapWay(label: way.label, category: other ?? category, stop: parts.last ?? "")
        }
    }

    /// The first way at each stop, up to the end or to another kind of matter.
    public static func usualWay(from stop: RoadmapStop, in category: MatterCategory) -> [RoadmapStop] {
        var way: [RoadmapStop] = []
        var here = stop
        while let next = ways(from: here, in: category).first(where: { $0.category == category }),
            let found = self.stop(next.stop, in: category), found != stop, !way.contains(found)
        {
            way.append(found)
            here = found
        }
        return way
    }

    /// The fewest stops from one to another, both included. Empty when there is no way.
    static func shortestWay(from first: RoadmapStop, to last: RoadmapStop, in category: MatterCategory) -> [RoadmapStop] {
        var ways = [[first]]
        var seen = [first.id]
        while !ways.isEmpty {
            let way = ways.removeFirst()
            guard let here = way.last else { continue }
            if here == last { return way }
            for next in self.ways(from: here, in: category) where next.category == category && !seen.contains(next.stop) {
                seen.append(next.stop)
                if let found = stop(next.stop, in: category) { ways.append(way + [found]) }
            }
        }
        return []
    }

    /// Stops by letter number ("CP 504", "lt11") or by words of the title.
    public static func find(_ text: String) -> [RoadmapPlace] {
        let wanted = plain(text)
        guard !wanted.isEmpty else { return [] }
        let isNumber = wanted.contains(where: \.isNumber)
        return MatterCategory.allCases.flatMap { category in
            stops(for: category).filter { stop in
                isNumber
                    ? stop.letters.contains { plain($0).hasPrefix(wanted) || digits(plain($0)).hasPrefix(wanted) }
                    : stop.title.lowercased().contains(text.tidied.lowercased())
            }.map { RoadmapPlace(category: category, stop: $0) }
        }
    }

    private static func plain(_ text: String) -> String {
        var text = text.lowercased()
        for word in ["letter", "notice", "form"] where text.hasPrefix(word) { text.removeFirst(word.count) }
        return text.filter { $0.isLetter || $0.isNumber }
    }

    private static func digits(_ text: String) -> String { String(text.drop { !$0.isNumber }) }
}
