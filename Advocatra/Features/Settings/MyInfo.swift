// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI
import UIKit

extension View {
    /// The practitioner's own numbers, one tap away in the top bar.
    func myInfo(_ model: AppModel) -> some View {
        toolbar { ToolbarItem(placement: .topBarTrailing) { MyInfoButton(model: model) } }
    }
}

struct MyInfoButton: View {
    let model: AppModel
    @State private var isShown = false

    var body: some View {
        Button("My Info", systemImage: "person.text.rectangle") { isShown = true }
            // Beside the form on an iPad, over its lower half on an iPhone.
            .popover(isPresented: $isShown) {
                MyInfoView(model: model)
                    .frame(minWidth: 360, idealWidth: 400, minHeight: 420, idealHeight: 640)
                    .presentationDetents([.medium, .large])
            }
    }
}

struct MyInfoView: View {
    let model: AppModel
    /// The label of what was copied last.
    @State private var copied: String?
    @State private var copies = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let facts = model.records.practice.facts
        NavigationStack {
            List {
                Section {
                    NavigationLink { LookUpView() } label: { Label("Look Up a Form, Law or Case", systemImage: "text.magnifyingglass") }
                }
                ForEach(facts) { fact in
                    Button { copy(fact) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(fact.label).font(.footnote).foregroundStyle(Color.quiet)
                                Text(fact.value).foregroundStyle(.primary).multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 12)
                            Image(systemName: copied == fact.label ? "checkmark" : "doc.on.doc")
                                .foregroundStyle(copied == fact.label ? Color.good : Color.accentColor)
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Copy \(fact.label), \(fact.value)")
                    .accessibilityAddTraits(copied == fact.label ? .isSelected : [])
                }
            }
            .overlay {
                if facts.isEmpty {
                    ContentUnavailableView {
                        Label("Nothing entered yet", systemImage: "person.text.rectangle")
                    } description: {
                        Text("Add your EA number, PTIN and CAF number once, and copy them from here.")
                    } actions: {
                        NavigationLink("Add Your Details") { PracticeForm(model: model) }.mainAction()
                    }
                }
            }
            .navigationTitle("My Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !facts.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { NavigationLink("Edit") { PracticeForm(model: model) } }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .sensoryFeedback(.success, trigger: copies)
    }

    private func copy(_ fact: PracticeFact) {
        UIPasteboard.general.string = fact.value
        withAnimation { copied = fact.label }
        copies += 1
        AccessibilityNotification.Announcement("\(fact.label) copied").post()
    }
}
