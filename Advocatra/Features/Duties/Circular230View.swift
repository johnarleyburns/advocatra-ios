// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// What the records say about the duties of Circular 230, for the whole practice, as a list to work through.
struct Circular230View: View {
    let model: AppModel

    var body: some View {
        let findings = Circular230.findings(in: model.records, today: model.today)
        let urgent = findings.filter(\.isUrgent)
        let others = findings.filter { !$0.isUrgent }
        ListColumns {
            if findings.isEmpty {
                Section {
                    Label("Nothing to do that shows in your records", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
                }
            }
            if !urgent.isEmpty {
                Section("Do first") { ForEach(urgent) { FindingRow(model: model, finding: $0, showsClient: true) } }
            }
            if !others.isEmpty {
                Section("To do") { ForEach(others) { FindingRow(model: model, finding: $0, showsClient: true) } }
            }
        } trailing: {
            Section {
                NavigationLink { YearlyCheckView(model: model) } label: {
                    LabeledContent("Yearly Check", value: model.records.duty(.yearlyCheck).map { DayText.text($0.day) } ?? "Never")
                }
                NavigationLink("Firm Policies") { PoliciesView(model: model) }
                Link("Read Circular 230", destination: URL(string: Circular230.source)!)
            } header: {
                Text("What the app cannot see")
            } footer: {
                Text(
                    "Advocatra checks what is in your records. It cannot judge a position, a conflict or a privilege, and an empty list does not "
                        + "mean that every rule is kept. You decide, and this is not legal advice.")
            }
        }
        .myInfo(model)
        .navigationTitle("Circular 230")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .duties) } }
    }
}

struct FindingRow: View {
    let model: AppModel
    let finding: Finding
    var showsClient = false
    @State private var concern: Concern?
    @State private var newConflict = false
    @State private var checkingConflict = false
    @State private var checkingPenalties = false
    @State private var givingNotice = false

    var body: some View {
        Group {
            switch finding.remedy {
            case .letter, .agreement:
                NavigationLink(value: ClientRoute(id: finding.taxpayerId ?? "")) { label }
            case .matter, .form8867:
                NavigationLink(value: MatterRoute(id: finding.matterId ?? "")) { label }
            case .details: NavigationLink { PracticeForm(model: model) } label: { label }
            case .education: NavigationLink { EducationView(model: model) } label: { label }
            case .yearlyCheck: NavigationLink { YearlyCheckView(model: model) } label: { label }
            case .policies: NavigationLink { PoliciesView(model: model) } label: { label }
            case .privacyNotice: button { givingNotice = true }
            case .concern: button { concern = finding.concernId.flatMap(model.records.concern) }
            case .conflictCheck: button { checkingConflict = true }
            case .penalties: button { checkingPenalties = true }
            }
        }
        .sheet(item: $concern) {
            ConcernForm(model: model, clientId: $0.taxpayerId, matterId: $0.matterId, concern: $0).presentationSizing(.page)
        }
        .sheet(isPresented: $newConflict) {
            ConcernForm(model: model, clientId: finding.taxpayerId ?? "", matterId: finding.matterId, concern: nil, kind: .conflict)
                .presentationSizing(.page)
        }
        .confirmationDialog(finding.title, isPresented: $checkingConflict, titleVisibility: .visible) {
            if finding.matterId == nil {
                Button("I Looked and Found No Conflict") {
                    model.save { $0.mark(.noConflict, taxpayerId: finding.taxpayerId, on: model.today, id: model.newId()) }
                }
            }
            Button("Write Down the Conflict") { newConflict = true }
        } message: {
            Text(
                "Is this client against another one? Could what you owe to another client, a former client, somebody else or yourself hold you "
                    + "back? (10.29)")
        }
        .sheet(isPresented: $givingNotice) {
            if let policy = model.records.policies?.current(.privacy) {
                NavigationStack {
                    PolicyPaperView(model: model, policy: policy, clientId: finding.taxpayerId)
                }
                .presentationSizing(.page)
            }
        }
        .confirmationDialog(finding.title, isPresented: $checkingPenalties, titleVisibility: .visible) {
            Button("Explained, or None Is Likely") {
                model.save {
                    $0.mark(.penalties, taxpayerId: finding.taxpayerId, matterId: finding.matterId, on: model.today, id: model.newId())
                }
            }
        } message: {
            Text(finding.about)
        }
    }

    private func button(_ action: @escaping () -> Void) -> some View {
        Button(action: action) { label.contentShape(Rectangle()) }.foregroundStyle(.primary)
    }

    private var label: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: finding.isUrgent ? "exclamationmark.circle.fill" : "circle")
                .foregroundStyle(finding.isUrgent ? Color.orange : .secondary)
                .accessibilityLabel(finding.isUrgent ? "Do first" : "To do")
            VStack(alignment: .leading, spacing: 2) {
                Text(finding.title)
                if showsClient, let client = finding.taxpayerId.flatMap(model.records.taxpayer) {
                    Text(client.name).font(.footnote).foregroundStyle(.secondary)
                }
                if let due = finding.due { Text(DueText.text(due, today: model.today)).font(.footnote).foregroundStyle(.orange) }
                Text(finding.about).font(.footnote).foregroundStyle(.secondary)
                SourceButton(citation: finding.section, title: finding.section.hasPrefix("10.") ? "Section \(finding.section)" : nil)
                    .font(.caption)
            }
        }
    }
}

/// The duties that leave no trace in the records.
struct YearlyCheckView: View {
    let model: AppModel
    @State private var checked: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                ForEach(Circular230.yearlyQuestions, id: \.section) { question in
                    Toggle(
                        isOn: Binding(
                            get: { checked.contains(question.section) },
                            set: { if $0 { checked.insert(question.section) } else { checked.remove(question.section) } })
                    ) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(question.text)
                            SourceButton(citation: question.section, title: "Section \(question.section)").font(.caption)
                        }
                    }
                }
            } footer: {
                Text("In our words, not those of the law. If one is not true, put it right before you tick it.")
            }
            Button("Record the Check of Today") {
                if model.save({ $0.mark(.yearlyCheck, taxpayerId: nil, on: model.today, id: model.newId()) }) { dismiss() }
            }
            .disabled(checked.count < Circular230.yearlyQuestions.count)
        }
        .myInfo(model)
        .navigationTitle("Yearly Check")
        .navigationBarTitleDisplayMode(.inline)
    }
}
