// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

extension FormInfo {
    var blank: URL? { Bundle.main.url(forResource: id, withExtension: "pdf") }

    func map() -> FormMap? {
        Bundle.main.url(forResource: id, withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }.flatMap { try? FormMap.read($0) }
    }
}

/// The forms begun for one matter.
struct FormsSection: View {
    let model: VaultFlowViewModel
    let matter: Matter
    @State private var choosing = false

    var body: some View {
        Section("Forms") {
            ForEach(model.records.forms(matterId: matter.id)) { draft in
                NavigationLink {
                    FormEditorView(model: model, draftId: draft.id)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(FormCatalog.form(draft.form)?.name ?? draft.form)
                        Text(FormCatalog.form(draft.form)?.title ?? "").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .swipeActions {
                    Button("Delete", role: .destructive) { model.save { $0.deleteForm(draft.id) } }
                }
            }
            Button("Start a Form", systemImage: "plus") { choosing = true }
        }
        .sheet(isPresented: $choosing) { FormPicker(model: model, matter: matter) }
    }
}

private struct FormPicker: View {
    let model: VaultFlowViewModel
    let matter: Matter
    @State private var search = ""
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let problem { Text(problem).foregroundStyle(.red) }
                ForEach(FormInfo.Topic.allCases, id: \.self) { topic in
                    let forms = FormCatalog.matching(search).filter { $0.topic == topic }
                    if !forms.isEmpty {
                        Section(topic.rawValue) {
                            ForEach(forms) { form in
                                Button {
                                    start(form)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(form.name).foregroundStyle(Color.primary)
                                        Text(form.use).font(.footnote).foregroundStyle(Color.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Number or purpose")
            .navigationTitle("Start a Form")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func start(_ form: FormInfo) {
        guard let map = form.map(), let client = model.records.taxpayer(matter.taxpayerId) else {
            problem = "The form could not be opened."
            return
        }
        let facts = FormFacts(client: client, matter: matter, practice: model.records.practice)
        let saved = model.save { records in
            records.save(
                FormDraft(
                    id: model.newId(), taxpayerId: client.id, matterId: matter.id, form: form.id, revision: map.revision,
                    values: map.prefilled(facts), changedAt: model.timestamp))
        }
        if saved { dismiss() } else { problem = "The form could not be saved." }
    }
}
