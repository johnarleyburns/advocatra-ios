// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// Every client on one map.
struct PracticeRoadmapView: View {
    let model: VaultFlowViewModel
    @State private var filter = Filter.everyone
    @State private var width: CGFloat = 0

    private enum Filter: String, CaseIterable {
        case everyone = "All"
        case me = "You"
        case client = "Client"
        case irs = "IRS"

        var waitingOn: Set<WaitingOn>? {
            switch self {
            case .everyone: nil
            case .me: [.me]
            case .client: [.client]
            case .irs: [.irs, .court]
            }
        }
    }

    var body: some View {
        let board = model.records.roadmapBoard(waitingOn: filter.waitingOn)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Picker("Waiting on", selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 480)
                RoadmapOverview(board: board)
                RoadmapMap(board: board, today: model.today, columns: max(1, min(3, Int(width / 340)))) { entry, label in
                    NavigationLink(value: MatterRoute(id: entry.id)) { label }.buttonStyle(.plain)
                }
                if !board.withoutMatter.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No open matter. Open the client to add one.").font(.subheadline.bold()).foregroundStyle(.secondary)
                        ForEach(board.withoutMatter) { client in
                            NavigationLink(client.name, value: ClientRoute(id: client.id)).frame(minHeight: 44)
                        }
                    }
                }
            }
            .padding()
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .toolbar { ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .roadmap) } }
        .navigationTitle("Roadmap")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The whole way of each of one client's open matters, with the stops still ahead.
struct ClientRoadmapView: View {
    let model: VaultFlowViewModel
    let clientId: String

    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 300), spacing: 32, alignment: .top)], alignment: .leading, spacing: 24
            ) {
                ForEach(model.records.matters(taxpayerId: clientId).filter { $0.status != .closed }) { matter in
                    VStack(alignment: .leading, spacing: 24) {
                        Text(matter.heading).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                        RoadmapMap(
                            board: model.records.roadmapJourney(matterId: matter.id), today: model.today,
                            isOneMatter: true
                        ) { entry, label in
                            NavigationLink(value: MatterRoute(id: entry.id)) { label }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(model.records.taxpayer(clientId)?.name ?? "Roadmap")
        .navigationBarTitleDisplayMode(.inline)
    }
}
