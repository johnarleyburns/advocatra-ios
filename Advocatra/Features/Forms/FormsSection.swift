// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

extension FormInfo {
    var blank: URL? { Bundle.main.url(forResource: id, withExtension: "pdf") }

    func map() -> FormMap? {
        Bundle.main.url(forResource: id, withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }.flatMap { try? FormMap.read($0) }
    }
}

extension AppModel {
    /// Begins a form with what the records know. Nil when it could not be saved.
    func startForm(_ form: FormInfo, matterId: String) -> String? {
        guard let map = form.map(), let matter = records.matter(matterId), let client = records.taxpayer(matter.taxpayerId)
        else { return nil }
        let id = newId()
        let facts = FormFacts(client: client, matter: matter, practice: records.practice)
        let saved = save { records in
            records.save(
                FormDraft(
                    id: id, taxpayerId: client.id, matterId: matter.id, form: form.id, revision: map.revision,
                    values: map.prefilled(facts), changedAt: timestamp))
        }
        return saved ? id : nil
    }
}

/// The forms that a matter needs at its stop, and those begun for it.
struct FormsSection: View {
    let model: AppModel
    let matter: Matter
    @State private var choosing = false
    @State private var authorizing = false
    @State private var handling: Handled?

    private struct Handled: Identifiable { let id: String }

    var body: some View {
        let guide = model.records.formGuide(matterId: matter.id)
        let listed = Set(guide.needs.compactMap(\.draftId))
        Section {
            ForEach(guide.needs) { need in needRow(need) }
            ForEach(model.records.forms(matterId: matter.id).filter { !listed.contains($0.id) }) { draft in
                NavigationLink {
                    FormEditorView(model: model, draftId: draft.id)
                } label: {
                    FormLabel(
                        name: FormCatalog.form(draft.form)?.name ?? draft.form,
                        detail: FormCatalog.form(draft.form)?.title ?? "")
                }
                .swipeActions {
                    Button("Delete", role: .destructive) { model.save { $0.deleteForm(draft.id) } }
                }
            }
            Button("Start a Form", systemImage: "plus") { choosing = true }
        } header: {
            Text("Forms")
        }
        .sheet(isPresented: $choosing) { FormPicker(model: model, matter: matter).presentationSizing(.page) }
        .sheet(item: $handling) {
            SignAndSendView(model: model, clientId: matter.taxpayerId, matterId: matter.id, form: $0.id).presentationSizing(.page)
        }
        .sheet(isPresented: $authorizing) {
            if let client = model.records.taxpayer(matter.taxpayerId) {
                AuthorizationFormView(model: model, client: client, kind: .form2848)
            }
        }
        if matter.status != .closed {
            Section {
                ForEach(guide.questions) { question($0) }
                DisclosureGroup("Questions for any stop") {
                    ForEach(guide.anytime) { question($0) }
                }
            } header: {
                Text("Which forms? \(Roadmap.current(of: matter).title)")
            } footer: {
                Text("A yes adds the form above. These are suggestions: you decide, and dates and limits come from the letter.")
            }
        }
    }

    @ViewBuilder private func needRow(_ need: FormNeed) -> some View {
        HStack {
            if need.id == AuthorizationForm.catalogId {
                Button {
                    authorizing = true
                } label: {
                    FormLabel(name: need.paper.name, detail: need.why)
                }
                .buttonStyle(.borderless)
                Spacer()
                stateMenu(need)
            } else if let form = FormCatalog.form(need.id) {
                NavigationLink {
                    if let draft = need.draftId {
                        FormEditorView(model: model, draftId: draft)
                    } else {
                        FormEditorView(model: model, starting: form, matterId: matter.id)
                    }
                } label: {
                    HStack {
                        FormLabel(name: need.paper.name, detail: need.why)
                        Spacer()
                        stateMenu(need)
                    }
                }
            } else {
                FormLabel(name: "\(need.paper.name): \(need.paper.title)", detail: need.why)
                Spacer()
                stateMenu(need)
            }
        }
        .swipeActions {
            if let draft = need.draftId {
                Button("Delete", role: .destructive) { model.save { $0.deleteForm(draft) } }
            }
        }
    }

    private func stateMenu(_ need: FormNeed) -> some View {
        Menu {
            ForEach([FormState.signed, .sent, .notNeeded], id: \.self) { state in
                Button(state.title) { model.save { $0.mark(need.id, state, matterId: matter.id) } }
            }
            if [.signed, .sent, .notNeeded].contains(need.state) {
                Button("Not done yet") { model.save { $0.mark(need.id, .needed, matterId: matter.id) } }
            }
            if FormHandling.of(need.id) != nil { Button("How to Sign and Send") { handling = Handled(id: need.id) } }
            if let source = URL(string: need.source) { Link("Read the Source", destination: source) }
        } label: {
            Text(need.state.title).font(.footnote.weight(.medium))
                .foregroundStyle(need.state.isOpen ? Color.accentColor : Color.quiet)
                .frame(minHeight: 44)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("\(need.paper.name): \(need.state.title)")
    }

    private func question(_ rule: FormRule) -> some View {
        Picker(
            rule.question ?? "",
            selection: Binding(
                get: { matter.formAnswers?[rule.id] },
                set: { answer in model.save { $0.answer(rule.id, answer, matterId: matter.id) } })
        ) {
            Text("Not answered").tag(Bool?.none)
            Text("Yes").tag(Bool?.some(true))
            Text("No").tag(Bool?.some(false))
        }
        .pickerStyle(.menu)
    }
}

private struct FormLabel: View {
    let name: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).foregroundStyle(Color.primary)
            Text(detail).font(.footnote).foregroundStyle(Color.quiet)
        }
        .multilineTextAlignment(.leading)
    }
}

private struct FormPicker: View {
    let model: AppModel
    let matter: Matter
    @State private var search = ""
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let problem { ProblemText(problem) }
                ForEach(FormInfo.Topic.allCases, id: \.self) { topic in
                    let forms = FormCatalog.matching(search).filter { $0.topic == topic }
                    if !forms.isEmpty {
                        Section(topic.rawValue) {
                            ForEach(forms) { form in
                                Button {
                                    start(form)
                                } label: {
                                    FormLabel(name: form.name, detail: form.use)
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Number or purpose")
            .myInfo(model)
            .navigationTitle("Start a Form")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func start(_ form: FormInfo) {
        if model.startForm(form, matterId: matter.id) != nil { dismiss() } else { problem = "The form could not be begun." }
    }
}
