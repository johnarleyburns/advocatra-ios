// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// What is questionable or owed with a client, and what the records say is missing.
struct ConcernsSection: View {
    let model: AppModel
    let clientId: String
    let matterId: String?
    @State private var raising = false
    @State private var editing: Concern?
    @State private var showsSettled = false

    var body: some View {
        let concerns = model.records.concerns(taxpayerId: clientId, matterId: matterId)
        let settled = concerns.filter { !$0.isOpen }
        let findings = Circular230.findings(clientId: clientId, in: model.records, today: model.today).filter {
            matterId == nil || $0.matterId == matterId
        }
        Section("Concerns and Circular 230") {
            Button("Raise a Concern", systemImage: "exclamationmark.bubble") { raising = true }
            ForEach(findings) { FindingRow(model: model, finding: $0) }
            if !settled.isEmpty {
                DisclosureGroup("Settled (\(settled.count))", isExpanded: $showsSettled) {
                    ForEach(settled) { concern in
                        Button { editing = concern } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(concern.title)
                                Text([concern.settledOn.map(DayText.text), concern.outcome].compactMap(\.self).joined(separator: " · "))
                                    .font(.footnote).foregroundStyle(Color.quiet).lineLimit(2)
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
        }
        .sheet(isPresented: $raising) {
            ConcernForm(model: model, clientId: clientId, matterId: matterId, concern: nil).presentationSizing(.page)
        }
        .sheet(item: $editing) {
            ConcernForm(model: model, clientId: clientId, matterId: $0.matterId, concern: $0).presentationSizing(.page)
        }
    }
}

struct ConcernForm: View {
    let model: AppModel
    let clientId: String
    let concern: Concern?
    @State private var matterId: String?
    @State private var kind: ConcernKind
    @State private var topic: ConcernTopic?
    @State private var text: String
    @State private var date: Date
    @State private var questions: [Row]
    @State private var steps: [String: String]
    @State private var attached: [String]
    @State private var outcome: String
    @State private var isPrivate: Bool
    @State private var problem: String?
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss

    private struct Row: Identifiable {
        let id = UUID()
        var question = ""
        var answer = ""
    }

    init(model: AppModel, clientId: String, matterId: String?, concern: Concern?, kind: ConcernKind = .question) {
        self.model = model
        self.clientId = clientId
        self.concern = concern
        let open = model.records.matters(taxpayerId: clientId).filter { $0.status != .closed }
        _matterId = State(initialValue: concern.map(\.matterId) ?? matterId ?? (open.count == 1 ? open[0].id : nil))
        _kind = State(initialValue: concern?.kind ?? kind)
        _topic = State(initialValue: concern?.topic)
        _text = State(initialValue: concern?.text ?? "")
        _date = State(initialValue: concern.flatMap { CaseDay.date(from: $0.raisedOn, calendar: .current) } ?? Date())
        _questions = State(initialValue: concern?.questions.map { Row(question: $0.question, answer: $0.answer) } ?? [])
        _steps = State(initialValue: concern?.steps ?? [:])
        _attached = State(initialValue: concern?.documentIds ?? [])
        _outcome = State(initialValue: concern?.outcome ?? "")
        _isPrivate = State(initialValue: concern?.isPrivate ?? true)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Kind", selection: $kind) { ForEach(ConcernKind.allCases, id: \.self) { Text($0.title).tag($0) } }
                    if kind == .question {
                        Picker("About", selection: $topic) {
                            Text("Choose").tag(ConcernTopic?.none)
                            ForEach(ConcernTopic.allCases, id: \.self) { Text($0.title).tag(ConcernTopic?.some($0)) }
                        }
                    }
                    Picker("Matter", selection: $matterId) {
                        Text("None").tag(String?.none)
                        ForEach(model.records.matters(taxpayerId: clientId)) { Text($0.heading).tag(Optional($0.id)) }
                    }
                    DatePicker("Noticed on", selection: $date, displayedComponents: .date)
                } footer: {
                    SourceText("\(kind.about) Circular 230, section \(kind.section).")
                }
                Section("What it is") {
                    TextField("What looks wrong, or what you need to know", text: $text, axis: .vertical).lineLimit(3...12)
                }
                asked
                if kind == .irsRequest {
                    NavigationLink { BinderView(model: model, clientId: clientId, matterId: matterId) } label: {
                        Label("Show or Export the Binder", systemImage: "books.vertical")
                    }
                }
                Section {
                    ForEach(kind.steps, id: \.self) { step in
                        Toggle(isOn: isTaken(step)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.title)
                                if let day = steps[step.rawValue] {
                                    Text(DayText.text(day)).font(.footnote).foregroundStyle(Color.quiet)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Steps")
                } footer: {
                    if kind == .conflict {
                        Text(
                            "The written confirmation has to come within 30 days of the consent, so Advocatra adds a task with that date. Attach each "
                                + "signed consent, and keep it for 36 months after the work has ended.")
                    }
                }
                Section {
                    if let client = model.records.taxpayer(clientId) {
                        NavigationLink {
                            ConcernLetterView(model: model, letter: letter(to: client), matterId: matterId) { attached.append($0) }
                        } label: {
                            Label(ConcernLetter.title(kind), systemImage: "envelope")
                        }
                    }
                } header: {
                    Text("Letter")
                } footer: {
                    Text("A first draft to change. It is filed with the client and attached here. Then mark the steps above that are done.")
                }
                attachments
                Section {
                    TextField("What you found or did, and why that is enough", text: $outcome, axis: .vertical).lineLimit(2...8)
                    if concern?.isOpen == false {
                        Button("Open It Again") { finish { $0.reopenConcern(concern?.id ?? "") } }
                    } else {
                        Button("Save and Settle") { save(settling: true) }.disabled(outcome.trimmed.isEmpty || text.trimmed.isEmpty)
                    }
                } header: {
                    Text("How it was settled")
                }
                PrivateSection(isPrivate: $isPrivate)
                if let problem { ProblemText(problem) }
                if concern != nil { Button("Delete Concern", role: .destructive) { confirmingDelete = true } }
            }
            .myInfo(model)
            .navigationTitle(concern == nil ? "Raise a Concern" : "Concern")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(concern == nil && !text.trimmed.isEmpty)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(settling: false) }.disabled(text.trimmed.isEmpty)
                }
            }
            .confirmationDialog("Delete this concern?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete Concern", role: .destructive) { finish { $0.deleteConcern(concern?.id ?? "") } }
            } message: {
                Text("What you asked and how it was settled goes too. If it shows your care, settle it instead.")
            }
        }
    }

    private var asked: some View {
        Section {
            ForEach($questions) { $row in
                VStack(alignment: .leading) {
                    TextField("Question", text: $row.question, axis: .vertical).font(.headline)
                    TextField("Answer", text: $row.answer, axis: .vertical)
                }
            }
            .onDelete { questions.remove(atOffsets: $0) }
            if kind == .question, let topic, !missing(topic).isEmpty {
                Button("Add Usual Questions", systemImage: "text.badge.plus") { questions += missing(topic).map { Row(question: $0) } }
            }
            Button("Add a Question", systemImage: "plus") { questions.append(Row()) }
        } header: {
            Text("Questions and answers")
        } footer: {
            if kind == .question {
                Text("Write them down when you ask. The usual questions are a start: change them, and delete what does not fit.")
            }
        }
    }

    /// With what is on the screen, saved or not.
    private func letter(to client: Taxpayer) -> ConcernLetter {
        ConcernLetter(
            concern: Concern(
                id: concern?.id ?? "", taxpayerId: clientId, matterId: matterId, kind: kind, topic: topic, text: text, raisedOn: model.today,
                questions: questions.map { AskedQuestion(question: $0.question, answer: $0.answer) }, isPrivate: isPrivate),
            client: client, practice: model.records.practice, matter: matterId.flatMap(model.records.matter)?.heading, day: model.today)
    }

    private func missing(_ topic: ConcernTopic) -> [String] {
        let here = Set(questions.map(\.question))
        return topic.questions.filter { !here.contains($0) }
    }

    private var attachments: some View {
        Section("Attached") {
            ForEach(attached, id: \.self) { id in
                if let document = model.records.documents.first(where: { $0.id == id }) {
                    NavigationLink { DocumentView(model: model, document: document) } label: {
                        Label(document.description, systemImage: "paperclip")
                    }
                }
            }
            .onDelete { attached.remove(atOffsets: $0) }
            let filed = model.records.documents(taxpayerId: clientId).filter { !attached.contains($0.id) }
            if !filed.isEmpty {
                Menu("Attach One Already Filed", systemImage: "folder") {
                    ForEach(filed) { document in Button(document.description) { attached.append(document.id) } }
                }
            }
            AddPDFMenu(title: "Attach a Paper") { pdf, name in
                problem = pdf == nil ? AddPDFMenu.problem : nil
                guard let pdf else { return }
                // Filed at once, so that it is safe whatever becomes of this form.
                let before = Set(model.records.documents.map(\.id))
                let saved = model.addDocument(
                    pdf: pdf, title: name.trimmed.nilIfEmpty ?? kind.title, type: .correspondence, clientId: clientId, matterId: matterId,
                    taxYear: nil, isPrivate: isPrivate)
                if saved { attached += model.records.documents.map(\.id).filter { !before.contains($0) } } else { takeProblem() }
            }
        }
    }

    private func isTaken(_ step: ConcernStep) -> Binding<Bool> {
        Binding(get: { steps[step.rawValue] != nil }, set: { steps[step.rawValue] = $0 ? model.today : nil })
    }

    private func save(settling: Bool) {
        var changed = Concern(
            id: concern?.id ?? model.newId(), taxpayerId: clientId, matterId: matterId, kind: kind, topic: kind == .question ? topic : nil,
            text: text.trimmed, raisedOn: CaseDay.string(from: date, calendar: .current),
            questions: questions.map { AskedQuestion(question: $0.question.trimmed, answer: $0.answer.trimmed) }
                .filter { !$0.question.isEmpty || !$0.answer.isEmpty },
            steps: concern?.steps ?? [:], documentIds: attached, isPrivate: isPrivate)
        changed.outcome = outcome.trimmed.nilIfEmpty
        changed.settledOn = concern?.settledOn
        if settling, kind != .question, kind.steps.contains(where: { steps[$0.rawValue] == nil }) {
            problem = "Take every step before you settle this one."
            return
        }
        finish { records in
            records.save(changed)
            for step in ConcernStep.allCases where steps[step.rawValue] != changed.day(of: step) {
                records.setStep(step, of: changed.id, on: steps[step.rawValue], taskId: model.newId())
            }
            if settling { records.settle(changed.id, outcome: outcome.trimmed, on: model.today) }
        }
    }

    private func finish(_ change: (inout PracticeRecords) -> Void) {
        if model.save({ change(&$0) }) { dismiss() } else { takeProblem() }
    }

    /// The front page's alert cannot show over this sheet.
    private func takeProblem() {
        problem = model.saveError
        model.saveError = nil
    }
}
