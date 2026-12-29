// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// The ? on a screen: what to do next here, and how things are done. The words are in `Help`.
struct HelpButton: View {
    let model: AppModel
    let topic: HelpTopic
    @State private var isShown = false

    var body: some View {
        Button("Help", systemImage: "questionmark.circle") { isShown = true }
            .sheet(isPresented: $isShown) { HelpView(next: Help.next(for: topic, in: model.records), entries: Help.entries(for: topic)) }
    }
}

private struct HelpView: View {
    let next: String?
    let entries: [HelpEntry]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let next {
                    Section("What to do next") { SourceText(next) }
                }
                Section("On this screen") {
                    ForEach(entries) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.question).font(.headline)
                            SourceText(entry.answer).foregroundStyle(Color.quiet)
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                    }
                }
                Section {
                    NavigationLink { LookUpView() } label: { Label("Look Up a Form, Law or Case", systemImage: "text.magnifyingglass") }
                }
            }
            .navigationTitle("Help")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
