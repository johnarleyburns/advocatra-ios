// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// Every client on one map.
struct PracticeRoadmapView: View {
    let model: AppModel
    @State private var filter = Filter.everyone
    @State private var width: CGFloat = 0
    @State private var everyStop = false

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
        let board = model.records.roadmapBoard(waitingOn: filter.waitingOn, everyStop: everyStop)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if width >= 600 {
                    HStack(spacing: 32) {
                        waitingOn.frame(maxWidth: 480)
                        Spacer(minLength: 0)
                        Toggle("Show every stop", isOn: $everyStop).fixedSize()
                    }
                    RoadmapOverview(board: board)
                } else {
                    waitingOn
                    RoadmapOverview(board: board)
                    Toggle("Show every stop", isOn: $everyStop)
                }
                RoadmapMap(board: board, today: model.today, columns: max(1, min(4, Int(width / 330))),
                    detail: everyStop ? .letters : .none) { entry, label in
                    NavigationLink(value: MatterRoute(id: entry.id)) { label }.buttonStyle(.plain)
                }
                if !board.withoutMatter.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No open matter. Open the client to add one.").font(.subheadline.bold()).foregroundStyle(Color.quiet)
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
        .myInfo(model)
        .navigationTitle("Roadmap")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var waitingOn: some View {
        Picker("Waiting on", selection: $filter) {
            ForEach(Filter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
    }
}

/// The whole way of each of one client's open matters, with the stops still ahead.
struct ClientRoadmapView: View {
    let model: AppModel
    let clientId: String
    @State private var everyStop: Bool

    init(model: AppModel, clientId: String, everyStop: Bool = false) {
        self.model = model
        self.clientId = clientId
        _everyStop = State(initialValue: everyStop)
    }

    var body: some View {
        ScrollView {
            Toggle("Show every stop", isOn: $everyStop).fixedSize()
                .frame(maxWidth: .infinity, alignment: .leading).padding([.horizontal, .top])
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 300), spacing: 32, alignment: .top)], alignment: .leading, spacing: 24
            ) {
                ForEach(model.records.matters(taxpayerId: clientId).filter { $0.status != .closed }) { matter in
                    VStack(alignment: .leading, spacing: 24) {
                        Text(matter.heading).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                        RoadmapMap(
                            board: model.records.roadmapJourney(matterId: matter.id, everyStop: everyStop),
                            today: model.today, isOneMatter: true, detail: everyStop ? .ways : .letters
                        ) { entry, label in
                            NavigationLink(value: MatterRoute(id: entry.id)) { label }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding()
        }
        .myInfo(model)
        .navigationTitle(model.records.taxpayer(clientId)?.name ?? "Roadmap")
        .navigationBarTitleDisplayMode(.inline)
    }
}
