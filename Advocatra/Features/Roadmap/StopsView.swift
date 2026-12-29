// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// Every stop of one kind of matter, line by line. A letter number finds stops of the other kinds too.
struct StopsView: View {
    let category: MatterCategory
    let current: String?
    let choose: (RoadmapWay) -> Void
    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    private struct Part: Identifiable {
        let title: String
        var stops: [RoadmapPlace]
        let id: Int
    }

    private var parts: [Part] {
        if !text.trimmed.isEmpty {
            let found = Roadmap.find(text)
            // The kind at hand first, then the others in their order.
            let kinds = [category] + MatterCategory.allCases.filter { $0 != category }
            return kinds.enumerated().compactMap { (index: Int, kind: MatterCategory) -> Part? in
                let stops = found.filter { $0.category == kind }
                return stops.isEmpty ? nil : Part(title: kind.title, stops: stops, id: index)
            }
        }
        var parts: [Part] = []
        for stop in Roadmap.stops(for: category) {
            if let last = parts.last, last.title == stop.line.rawValue {
                parts[parts.count - 1].stops.append(RoadmapPlace(category: category, stop: stop))
            } else {
                parts.append(Part(title: stop.line.rawValue, stops: [RoadmapPlace(category: category, stop: stop)], id: parts.count))
            }
        }
        return parts
    }

    var body: some View {
        List {
            ForEach(parts) { part in
                Section(part.title) {
                    ForEach(part.stops) { row($0) }
                }
            }
        }
        .overlay {
            if parts.isEmpty {
                ContentUnavailableView(
                    "No stop found", systemImage: "magnifyingglass",
                    description: Text("Type the number at the top or bottom of the letter, such as CP504, LT11 or 3172, or a word."))
            }
        }
        .searchable(text: $text, prompt: "Letter number or word")
        .autocorrectionDisabled()
        .navigationTitle("All Stops")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ place: RoadmapPlace) -> some View {
        Button {
            choose(place.way)
            dismiss()
        } label: {
            StopLabel(stop: place.stop, isHere: place.category == category && place.stop.id == current)
        }
    }
}

/// A stop with its letters and what it means.
struct StopLabel: View {
    let stop: RoadmapStop
    let isHere: Bool
    @ScaledMetric(relativeTo: .body) private var symbol: CGFloat = 24

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: stop.kind.symbol).foregroundStyle(stop.line.color).frame(width: symbol).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(stop.title).fontWeight(isHere ? .semibold : .regular).foregroundStyle(Color.primary)
                if !stop.letters.isEmpty {
                    Text(stop.letters.joined(separator: ", ")).font(.footnote).foregroundStyle(Color.primary)
                }
                Text(stop.about).font(.footnote).foregroundStyle(Color.secondary)
            }
            Spacer(minLength: 0)
            if isHere { Image(systemName: "checkmark").foregroundStyle(Color.accentColor).accessibilityLabel("Here now") }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
