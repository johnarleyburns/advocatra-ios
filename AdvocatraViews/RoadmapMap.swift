// SPDX-License-Identifier: AGPL-3.0-only
//
// The map as transit lines. It lives outside the app so that CI can draw it
// and a person can look at the picture before it ships.
import AdvocatraCore
import SwiftUI

extension RoadmapStopKind {
    /// After the key of the IRS map.
    public var symbol: String {
        switch self {
        case .process: "gearshape.circle.fill"
        case .notice: "exclamationmark.triangle.fill"
        case .decision: "arrow.triangle.branch"
        case .end: "minus.circle.fill"
        }
    }
}

/// How much is written beside each stop.
public enum RoadmapDetail: Sendable {
    case none
    /// The letters that the IRS sends there.
    case letters
    /// The letters, and where each way leads.
    case ways
}

/// Every line with its stops, top to bottom. The lines do not touch, because
/// the IRS process has no single path through them.
public struct RoadmapMap<Row: View>: View {
    private let board: RoadmapBoard
    private let today: String
    private let isOneMatter: Bool
    private let columns: Int
    private let detail: RoadmapDetail
    private let row: (RoadmapEntry, RoadmapEntryLabel) -> Row

    /// `row` wraps each client's label, for example in a link.
    public init(
        board: RoadmapBoard, today: String, isOneMatter: Bool = false, columns: Int = 1, detail: RoadmapDetail = .none,
        @ViewBuilder row: @escaping (RoadmapEntry, RoadmapEntryLabel) -> Row
    ) {
        self.board = board
        self.today = today
        self.isOneMatter = isOneMatter
        self.columns = columns
        self.detail = detail
        self.row = row
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 32) {
            ForEach(Array(board.columns(columns).enumerated()), id: \.offset) { _, lines in
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(lines) { line in
                        VStack(alignment: .leading, spacing: 0) {
                            header(line)
                            ForEach(line.stations) { station in
                                stationRow(station, line, isLast: station.id == line.stations.last?.id)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func header(_ line: RoadmapBoardLine) -> some View {
        HStack(spacing: 8) {
            Text(line.kind.rawValue)
                .font(.subheadline.bold())
                .foregroundStyle(line.stations.isEmpty ? AnyShapeStyle(Color.quiet) : AnyShapeStyle(Color.onFill))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background {
                    if line.stations.isEmpty {
                        Capsule().stroke(line.kind.color, lineWidth: 1.5)
                    } else {
                        Capsule().fill(line.kind.color)
                    }
                }
            if !isOneMatter {
                Text(line.count == 0 ? "Nobody here" : "\(line.count)")
                    .font(.subheadline).foregroundStyle(Color.quiet).monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func stationRow(_ station: RoadmapStation, _ line: RoadmapBoardLine, isLast: Bool) -> some View {
        let isHere = !station.entries.isEmpty
        let color = line.kind.color
        return HStack(alignment: .top, spacing: 12) {
            // The track runs behind the stop, from the header down to the last stop.
            VStack(spacing: 0) {
                Rectangle().fill(color).frame(width: 6, height: 14)
                Circle()
                    .fill(isHere || station.isPassed ? AnyShapeStyle(color) : AnyShapeStyle(.background))
                    .stroke(color, lineWidth: 4)
                    .frame(width: isHere ? 22 : 12, height: isHere ? 22 : 12)
                Rectangle().fill(isLast ? .clear : color).frame(width: 6).frame(maxHeight: .infinity)
            }
            .frame(width: 26)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(station.stop.title)
                        .font(isHere ? .body.weight(.semibold) : .subheadline)
                        .foregroundStyle(isHere ? .primary : Color.quiet)
                    if line.kind == .other, !isOneMatter {
                        Text(station.category.title).font(.caption).foregroundStyle(Color.quiet)
                    }
                    if detail != .none, !station.stop.letters.isEmpty {
                        Label(station.stop.letters.joined(separator: ", "), systemImage: "envelope")
                            .font(.caption).foregroundStyle(Color.quiet)
                    }
                    if detail == .ways {
                        ForEach(Roadmap.ways(from: station.stop, in: station.category)) { way in
                            Label(destination(way, from: station.category), systemImage: "arrow.turn.down.right")
                                .font(.caption).foregroundStyle(Color.quiet)
                        }
                    }
                    if isHere, station.stop.waitingOn != .nobody {
                        Text("Waiting on: \(station.stop.waitingOn.rawValue)")
                            .font(.footnote)
                            .foregroundStyle(Color.quiet)
                    }
                }
                ForEach(station.entries) { entry in
                    row(entry, RoadmapEntryLabel(entry: entry, today: today, color: color, isOneMatter: isOneMatter))
                }
            }
            .padding(.top, isHere ? 13 : 10)
            .padding(.bottom, isHere ? 8 : 0)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// "Paid → Done", or with the kind of matter where the way leaves this one.
private func destination(_ way: RoadmapWay, from category: MatterCategory) -> String {
    let stop = Roadmap.stop(way.stop, in: way.category)?.title ?? ""
    if way.category == category, way.label == stop { return stop }
    return "\(way.label) → \(way.category == category ? "" : way.category.title + ", ")\(stop)"
}

/// One client at a stop.
public struct RoadmapEntryLabel: View {
    let entry: RoadmapEntry
    let today: String
    let color: Color
    let isOneMatter: Bool

    public var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(isOneMatter ? "Here now" : entry.clientName).font(.subheadline.weight(.medium))
                if !isOneMatter { Text(entry.heading).font(.footnote).foregroundStyle(Color.quiet) }
                if let due = entry.nextDue {
                    Text(due < today ? "Overdue since \(CaseDay.american(due))" : "Next deadline \(CaseDay.american(due))")
                        .font(.footnote)
                        .foregroundStyle(due < today ? AnyShapeStyle(Color.problem) : AnyShapeStyle(Color.quiet))
                }
                if entry.openForms > 0 {
                    Text(entry.openForms == 1 ? "1 form to finish" : "\(entry.openForms) forms to finish")
                        .font(.footnote).foregroundStyle(Color.quiet)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary).accessibilityHidden(true)
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(color.opacity(Palette.tint), in: RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// All lines side by side with how many matters stand on each: the whole
/// practice in one glance. With large text the lines stand under each other.
public struct RoadmapOverview: View {
    private let board: RoadmapBoard
    @ScaledMetric(relativeTo: .footnote) private var circle: CGFloat = 28

    public init(board: RoadmapBoard) { self.board = board }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            strip
            list
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Roadmap of all clients")
        .accessibilityValue(
            board.lines.filter { $0.count > 0 }.map { "\($0.kind.rawValue): \($0.count)" }.joined(separator: ", "))
    }

    private var strip: some View {
        HStack(alignment: .top, spacing: 2) {
            ForEach(board.lines) { line in
                VStack(spacing: 4) {
                    ZStack {
                        // Nobody on a line: thinner, not only paler.
                        Capsule().fill(line.kind.color).frame(height: line.count == 0 ? 2 : 6)
                        if line.count > 0 { count(line) }
                    }
                    .frame(height: circle + 6)
                    Text(line.kind.shortTitle)
                        .font(.caption2)
                        .foregroundStyle(line.count == 0 ? Color.quiet : .primary)
                        .fixedSize()
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(board.lines.filter { $0.count > 0 }) { line in
                HStack(spacing: 12) {
                    count(line)
                    Text(line.kind.rawValue).font(.subheadline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func count(_ line: RoadmapBoardLine) -> some View {
        Text("\(line.count)").font(.footnote.bold()).monospacedDigit().fixedSize()
            .frame(minWidth: circle, minHeight: circle)
            .background { Circle().fill(.background).stroke(line.kind.color, lineWidth: 4) }
    }
}

/// One matter's own line, small enough for a list row: the last stops behind it, where it stands, and
/// the first ones of the usual way ahead. What is behind is filled, and what is ahead is hollow.
public struct MatterTrack: View {
    private let matter: Matter

    public init(matter: Matter) { self.matter = matter }

    public var body: some View {
        let here = Roadmap.current(of: matter)
        let behind = Roadmap.passed(by: matter).suffix(6)
        let ahead = Roadmap.usualWay(from: here, in: matter.category).filter { !behind.contains($0) }.prefix(12 - behind.count)
        HStack(spacing: 0) {
            ForEach(Array((behind + [here] + ahead).enumerated()), id: \.element.id) { index, stop in
                let color = stop.line.color
                if index > 0 {
                    Rectangle().fill(color).frame(height: index <= behind.count ? 4 : 1.5)
                }
                Circle()
                    .fill(index < behind.count ? AnyShapeStyle(color) : AnyShapeStyle(.background))
                    .stroke(color, lineWidth: stop == here ? 4 : 1.5)
                    .frame(width: stop == here ? 16 : 8, height: stop == here ? 16 : 8)
            }
        }
        .frame(height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("On the \(here.line.rawValue) line, at \(here.title)")
    }
}
