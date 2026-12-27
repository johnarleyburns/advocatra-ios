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
        var stops: [(category: MatterCategory, stop: RoadmapStop)]
        let id: Int
    }

    private var parts: [Part] {
        if !text.trimmed.isEmpty {
            let found = Roadmap.find(text)
            // The kind at hand first, then the others in their order.
            return ([category] + MatterCategory.allCases.filter { $0 != category }).enumerated().compactMap { index, kind in
                let stops = found.filter { $0.category == kind }
                return stops.isEmpty ? nil : Part(title: kind.title, stops: stops, id: index)
            }
        }
        var parts: [Part] = []
        for stop in Roadmap.stops(for: category) {
            if let last = parts.last, last.title == stop.line.rawValue {
                parts[parts.count - 1].stops.append((category, stop))
            } else {
                parts.append(Part(title: stop.line.rawValue, stops: [(category, stop)], id: parts.count))
            }
        }
        return parts
    }

    var body: some View {
        List {
            ForEach(parts) { part in
                Section(part.title) {
                    ForEach(part.stops, id: \.stop.id) { found in
                        Button {
                            choose(RoadmapWay(label: found.stop.title, category: found.category, stop: found.stop.id))
                            dismiss()
                        } label: {
                            StopLabel(stop: found.stop, isHere: found.category == category && found.stop.id == current)
                        }
                    }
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
}

/// A stop with its letters and what it means.
struct StopLabel: View {
    let stop: RoadmapStop
    let isHere: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: stop.kind.symbol).foregroundStyle(stop.line.color).frame(width: 24).accessibilityHidden(true)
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
