// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

struct MatterForm: View {
    let model: VaultFlowViewModel
    let clientId: String
    let matter: Matter?
    @State private var category: MatterCategory
    @State private var title: String
    @State private var years: String
    @State private var docket: String
    @State private var notes: String
    @State private var joint: Bool
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: VaultFlowViewModel, clientId: String, matter: Matter?) {
        self.model = model
        self.clientId = clientId
        self.matter = matter
        _category = State(initialValue: matter?.category ?? .returnPreparation)
        _title = State(initialValue: matter?.matterType ?? "")
        _years = State(initialValue: TaxYears.text(matter?.taxYears ?? []))
        _docket = State(initialValue: matter?.taxCourtDetails?.docketNumber ?? "")
        _joint = State(initialValue: matter?.isJoint == true)
        _notes = State(initialValue: matter?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Kind", selection: $category) {
                        ForEach(MatterCategory.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    TextField(
                        category == .returnPreparation ? "Return, such as Form 1040" : "Title, such as Office audit",
                        text: $title)
                    TextField("Tax years, such as 2021-2023", text: $years)
                        .keyboardType(.numbersAndPunctuation)
                    if category == .taxCourt { TextField("Docket number", text: $docket) }
                    if let spouse { Toggle("Joint with \(spouse.name)", isOn: $joint) }
                } footer: {
                    if let matter, matter.category != category {
                        Text("Another kind of matter has another roadmap, so it starts at the first stop.")
                    } else if spouse != nil {
                        Text("New forms for a joint matter name both spouses. Forms already begun do not change.")
                    }
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical).lineLimit(3...10)
                }
                if let problem { Text(problem).foregroundStyle(.red) }
            }
            .navigationTitle(matter == nil ? "New Matter" : "Edit Matter")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(!title.isEmpty)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(title.trimmed.isEmpty)
                }
            }
        }
    }

    private var spouse: Spouse? {
        model.records.taxpayer(clientId).flatMap { $0.type == .individual ? $0.spouse : nil }
    }

    private func save() {
        guard let taxYears = TaxYears.parse(years) else {
            problem = "Write the years like 2023 or 2021-2023."
            return
        }
        var court = matter?.taxCourtDetails
        if category == .taxCourt {
            court = court ?? TaxCourtDetails()
            court?.docketNumber = docket.trimmed.nilIfEmpty
        }
        let saved = model.save { records in
            records.save(
                try Matter(
                    id: matter?.id ?? model.newId(), taxpayerId: clientId, category: category,
                    matterType: title.trimmed, status: matter?.status ?? .open, taxYears: taxYears,
                    openedDate: matter?.openedDate ?? model.today, closedDate: matter?.closedDate,
                    assignedPractitioner: matter?.assignedPractitioner, notes: notes.trimmed.nilIfEmpty,
                    taxCourtDetails: court, roadmapStop: matter?.roadmapStop,
                    formAnswers: matter?.formAnswers, formStates: matter?.formStates,
                    isJoint: joint ? true : nil))
        }
        if saved {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}
