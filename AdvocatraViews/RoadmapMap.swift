// SPDX-License-Identifier: AGPL-3.0-only
//
// The map as transit lines. It lives outside the app so that CI can draw it
// and a person can look at the picture before it ships.
import AdvocatraCore
import SwiftUI

extension RoadmapLine {
    public var color: Color {
        switch self {
        case .preparation: .blue
        case .processing: .teal
        case .exam: .orange
        case .appeals: .purple
        case .litigation: .red
        case .collection: .green
        case .other: .brown
        case .done: .gray
        }
    }
}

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
                .foregroundStyle(line.stations.isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background {
                    if line.stations.isEmpty {
                        Capsule().stroke(line.kind.color.opacity(0.5), lineWidth: 1.5)
                    } else {
                        // Darkened, so that white text reads on every line's color.
                        Capsule().fill(line.kind.color).overlay(Capsule().fill(.black.opacity(0.25)))
                    }
                }
            if !isOneMatter {
                Text(line.count == 0 ? "Nobody here" : "\(line.count)")
                    .font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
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
                        .foregroundStyle(isHere ? .primary : .secondary)
                    if line.kind == .other, !isOneMatter {
                        Text(station.category.title).font(.caption).foregroundStyle(.secondary)
                    }
                    if detail != .none, !station.stop.letters.isEmpty {
                        Label(station.stop.letters.joined(separator: ", "), systemImage: "envelope")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if detail == .ways {
                        ForEach(Roadmap.ways(from: station.stop, in: station.category)) { way in
                            Label(destination(way, from: station.category), systemImage: "arrow.turn.down.right")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if isHere, station.stop.waitingOn != .nobody {
                        Text("Waiting on: \(station.stop.waitingOn.rawValue)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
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
                if !isOneMatter { Text(entry.heading).font(.footnote).foregroundStyle(.secondary) }
                if let due = entry.nextDue {
                    Text(due < today ? "Overdue since \(CaseDay.american(due))" : "Next deadline \(CaseDay.american(due))")
                        .font(.footnote)
                        .foregroundStyle(due < today ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                }
                if entry.openForms > 0 {
                    Text(entry.openForms == 1 ? "1 form to finish" : "\(entry.openForms) forms to finish")
                        .font(.footnote).foregroundStyle(.secondary)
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
        .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// All lines side by side with how many matters stand on each: the whole
/// practice in one glance.
public struct RoadmapOverview: View {
    private let board: RoadmapBoard

    public init(board: RoadmapBoard) { self.board = board }

    public var body: some View {
        HStack(alignment: .top, spacing: 2) {
            ForEach(board.lines) { line in
                VStack(spacing: 4) {
                    ZStack {
                        Capsule().fill(line.kind.color.opacity(line.count == 0 ? 0.3 : 1)).frame(height: 6)
                        if line.count > 0 {
                            Circle().fill(.background).stroke(line.kind.color, lineWidth: 4).frame(width: 28, height: 28)
                            Text("\(line.count)").font(.system(size: 13, weight: .bold)).monospacedDigit()
                        }
                    }
                    .frame(height: 34)
                    Text(line.kind.shortTitle)
                        .font(.system(size: 10))
                        .foregroundStyle(line.count == 0 ? .secondary : .primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Roadmap of all clients")
        .accessibilityValue(
            board.lines.filter { $0.count > 0 }.map { "\($0.kind.rawValue): \($0.count)" }.joined(separator: ", "))
    }
}

/// One matter's own line, small enough for a list row: the last stops behind it, where it stands, and
/// the first ones of the usual way ahead.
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
                    Rectangle().fill(color.opacity(index <= behind.count ? 1 : 0.3)).frame(height: 4)
                }
                Circle()
                    .fill(
                        stop == here
                            ? AnyShapeStyle(.background) : AnyShapeStyle(color.opacity(index < behind.count ? 1 : 0.3)))
                    .stroke(color, lineWidth: stop == here ? 4 : 0)
                    .frame(width: stop == here ? 16 : 8, height: stop == here ? 16 : 8)
            }
        }
        .frame(height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("On the \(here.line.rawValue) line")
    }
}
