// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

struct MatterForm: View {
    let model: AppModel
    let clientId: String
    let matter: Matter?
    @State private var category: MatterCategory
    @State private var title: String
    @State private var years: String
    /// Only asked for a new matter. Later it is moved on the matter itself.
    @State private var stop: String?
    @State private var docket: String
    @State private var notes: String
    @State private var joint: Bool
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, clientId: String, matter: Matter?) {
        self.model = model
        self.clientId = clientId
        self.matter = matter
        _category = State(initialValue: matter?.category ?? .returnPreparation)
        _stop = State(initialValue: Roadmap.stops(for: matter?.category ?? .returnPreparation)[0].id)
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
                    Picker(
                        "Kind",
                        selection: Binding(
                            get: { category },
                            set: {
                                category = $0
                                stop = Roadmap.stops(for: $0)[0].id
                            })
                    ) {
                        ForEach(MatterCategory.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    TextField(
                        category == .returnPreparation ? "Return, such as Form 1040" : "Name, such as Office audit",
                        text: $title)
                    if category == .taxCourt { TextField("Docket number", text: $docket) }
                    if let spouse { Toggle("Joint with \(spouse.name)", isOn: $joint) }
                } footer: {
                    if let matter, matter.category != category {
                        Text("Another kind of matter has another roadmap, so it starts at the first stop.")
                    } else if spouse != nil {
                        Text("New forms for a joint matter name both spouses. Forms already begun do not change.")
                    }
                }
                Section {
                    TextField("Such as 2023, or 2019, 2021-2023", text: $years)
                        .keyboardType(.numbersAndPunctuation)
                        .accessibilityLabel("Tax years")
                } header: {
                    Text("Tax years")
                } footer: {
                    Text(
                        TaxYears.parse(years) == nil
                            ? "Write the years like 2023 or 2021-2023."
                            : "Every year that moves together. Add another matter for years that stand somewhere else.")
                }
                if matter == nil {
                    Section {
                        NavigationLink {
                            StopsView(category: category, current: stop) { found in
                                category = found.category
                                stop = found.stop
                            }
                        } label: {
                            LabeledContent(
                                "Where it is now", value: stop.flatMap { Roadmap.stop($0, in: category)?.title } ?? "")
                        }
                    } header: {
                        Text("Roadmap")
                    } footer: {
                        Text("Where this case stands today. If there is a letter, search for its number, such as CP504 or LT11, and the kind is set too.")
                    }
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical).lineLimit(3...10)
                }
                if let problem { Text(problem).foregroundStyle(.red) }
            }
            .myInfo(model)
            .navigationTitle(matter == nil ? "New Matter" : "Edit Matter")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(!title.isEmpty)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(TaxYears.parse(years) == nil)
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
            guard let matter else {
                return try records.open(
                    NewMatter(category: category, title: title, years: years, stop: stop), id: model.newId(),
                    clientId: clientId, on: model.today, entryId: model.newId(), at: model.timestamp,
                    docket: docket.trimmed.nilIfEmpty, notes: notes.trimmed.nilIfEmpty, isJoint: joint)
            }
            records.save(
                try Matter(
                    id: matter.id, taxpayerId: clientId, category: category,
                    matterType: title.trimmed.nilIfEmpty ?? category.title, status: matter.status, taxYears: taxYears,
                    openedDate: matter.openedDate, closedDate: matter.closedDate,
                    assignedPractitioner: matter.assignedPractitioner, notes: notes.trimmed.nilIfEmpty,
                    taxCourtDetails: court, roadmapStop: matter.roadmapStop, roadmapPassed: matter.roadmapPassed,
                    formAnswers: matter.formAnswers, formStates: matter.formStates,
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
