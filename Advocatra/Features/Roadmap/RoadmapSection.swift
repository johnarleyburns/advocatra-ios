// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// On a matter: the stop where it stands, what that means, and the ways on from there.
struct RoadmapSection: View {
    let model: AppModel
    let matter: Matter
    /// Opens the matter that goes on from this one.
    let open: (String) -> Void
    /// A way into another kind of matter, until the person has said what becomes of this one.
    @State private var leaving: RoadmapWay?
    @State private var isListing = false
    /// Chosen in the list, and taken once the list is gone, because it can lead to a question.
    @State private var found: RoadmapWay?

    var body: some View {
        let here = Roadmap.current(of: matter)
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Label {
                    Text(here.title).font(.headline)
                } icon: {
                    Image(systemName: here.kind.symbol).foregroundStyle(here.line.color)
                }
                Text(here.waitingOn == .nobody ? here.line.rawValue : "\(here.line.rawValue) · Waiting on: \(here.waitingOn.rawValue)")
                    .font(.footnote).foregroundStyle(.secondary)
                SourceText(here.about).font(.subheadline)
                if !here.letters.isEmpty {
                    SourceText(here.letters.joined(separator: ", ")).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
            .confirmationDialog(
                "Go on in \(leaving?.category.title ?? "")?", isPresented: Binding(get: { leaving != nil }, set: { if !$0 { leaving = nil } }),
                titleVisibility: .visible, presenting: leaving
            ) { way in
                Button("Open It and Close This One") { goOn(way, closing: true) }
                Button("Open It and Keep This One") { goOn(way, closing: false) }
            } message: { way in
                Text(
                    "This opens a new matter at \"\(Roadmap.stop(way.stop, in: way.category)?.title ?? "")\" for the same client and years. "
                        + "Papers, notes and tasks stay with this one.")
            }
            .sheet(isPresented: $isListing, onDismiss: { if let found { take(found) }; found = nil }) {
                NavigationStack {
                    StopsView(category: matter.category, current: here.id) { found = $0 }
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { isListing = false } } }
                }
                .presentationSizing(.page)
            }
            if let page = URL(string: here.source) { Link("What the IRS Says", destination: page) }
            if matter.status != .closed {
                ForEach(Roadmap.ways(from: here, in: matter.category)) { way in
                    Button { take(way) } label: { WayLabel(way: way, isLeaving: way.category != matter.category) }
                }
                Button("All Stops and Letters", systemImage: "list.bullet") { isListing = true }
            }
        } header: {
            Text("Roadmap")
        } footer: {
            if matter.status != .closed {
                Text("Tap what happened. If it is not here, find the stop or the letter number in the list.")
            }
        }
    }

    private func take(_ way: RoadmapWay) {
        guard way.category == matter.category else { return leaving = way }
        guard let stop = Roadmap.stop(way.stop, in: way.category) else { return }
        model.save { $0.move(matterId: matter.id, to: stop, entryId: model.newId(), at: model.timestamp) }
    }

    private func goOn(_ way: RoadmapWay, closing: Bool) {
        let id = model.newId()
        let saved = model.save {
            try $0.goOn(
                matterId: matter.id, way: way, newId: id, closing: closing, on: model.today,
                entryIds: [model.newId(), model.newId(), model.newId()], at: model.timestamp)
        }
        if saved { open(id) }
    }
}

private struct WayLabel: View {
    let way: RoadmapWay
    let isLeaving: Bool

    var body: some View {
        let stop = Roadmap.stop(way.stop, in: way.category)
        HStack(spacing: 12) {
            Image(systemName: "arrow.turn.down.right").foregroundStyle(stop?.line.color ?? .secondary).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(way.label).foregroundStyle(Color.primary)
                Text((isLeaving ? "\(way.category.title): " : "") + (stop?.title ?? ""))
                    .font(.footnote).foregroundStyle(Color.secondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
