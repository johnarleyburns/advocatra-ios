// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// The list of places that clients come from.
struct ClientSourcesView: View {
    let model: VaultFlowViewModel
    @State private var editing: ClientSource?
    @State private var isNaming = false
    @State private var name = ""

    var body: some View {
        List {
            Section {
                ForEach(model.records.clientSources) { source in
                    let count = model.records.clientCount(sourceId: source.id)
                    Button { ask(source) } label: {
                        LabeledContent(source.name, value: count == 1 ? "1 client" : "\(count) clients")
                    }
                    .foregroundStyle(.primary)
                    .swipeActions {
                        if count == 0 {
                            Button("Delete", role: .destructive) { model.save { $0.deleteSource(source.id) } }
                        }
                    }
                }
                Button("Add a Source", systemImage: "plus") { ask(nil) }
            } footer: {
                Text("Tap one to rename it. Swipe to delete one that no client has.")
            }
        }
        .navigationTitle("Client Sources")
        .navigationBarTitleDisplayMode(.inline)
        .alert(editing == nil ? "New Source" : "Rename Source", isPresented: $isNaming) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                guard let name = name.trimmed.nilIfEmpty else { return }
                model.save { $0.save(ClientSource(id: editing?.id ?? model.newId(), name: name)) }
            }
        }
    }

    private func ask(_ source: ClientSource?) {
        editing = source
        name = source?.name ?? ""
        isNaming = true
    }
}
