// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import SwiftUI

enum PolicyPaper {
    @MainActor static func pdf(_ kind: PolicyKind, model: AppModel) -> Data? {
        LetterRenderer.pdf(text: "# \(kind.title)\n\n" + kind.text(model.records, day: model.today), signers: [], title: kind.title)
    }
}

/// Every written policy of the firm, and whether it is on file and looked after.
struct PoliciesView: View {
    let model: AppModel

    var body: some View {
        List {
            Section {
                ForEach(PolicyKind.allCases, id: \.self) { kind in
                    NavigationLink { PolicyView(model: model, kind: kind) } label: { row(kind) }
                }
            } footer: {
                Text(
                    "Starter texts by Advocatra, with their sources. No lawyer has reviewed them, and they are not legal advice. Read each one, "
                        + "and change what does not fit your firm.")
            }
            Section("Sources") {
                Link("IRS Publication 5708: Creating a WISP", destination: URL(string: "https://www.irs.gov/pub/irs-pdf/p5708.pdf")!)
                Link(
                    "FTC Safeguards Rule",
                    destination: URL(string: "https://www.ftc.gov/business-guidance/resources/safeguards-rule-what-your-business-needs-know")!)
            }
        }
        .myInfo(model)
        .navigationTitle("Firm Policies")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .policies) } }
    }

    private func row(_ kind: PolicyKind) -> some View {
        let book = model.records.policies ?? PolicyBook()
        let policy = book.current(kind)
        let isDue = book.isDue(kind, today: model.today)
        let isExpected = kind.isExpected(of: model.records.practice.designation)
        return Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(kind.title)
                Text(kind.about).font(.footnote).foregroundStyle(.secondary)
                Group {
                    if let policy {
                        Text(isDue ? "Review it: last looked at \(DayText.text(policy.lastLook))" : "Adopted \(DayText.text(policy.adoptedOn))")
                    } else {
                        Text(isExpected ? "Not on file" : "Optional for you")
                    }
                }
                .font(.footnote).foregroundStyle(policy == nil && isExpected || isDue ? Color.orange : .secondary)
            }
        } icon: {
            Image(systemName: policy == nil ? "circle.dashed" : isDue ? "clock.badge.exclamationmark" : "checkmark.circle.fill")
                .foregroundStyle(policy != nil && !isDue ? Color.green : .secondary)
        }
    }
}

/// Filling in, adopting, showing and reviewing one policy.
struct PolicyView: View {
    let model: AppModel
    let kind: PolicyKind
    @State private var book: PolicyBook
    @State private var confirming = false
    @State private var problem: String?

    init(model: AppModel, kind: PolicyKind) {
        self.model = model
        self.kind = kind
        _book = State(initialValue: model.records.policies ?? PolicyBook())
    }

    private var draft: PracticeRecords {
        var records = model.records
        records.policies = book
        return records
    }

    var body: some View {
        let problems = kind.problems(draft)
        ListColumns {
            onFile
            if !kind.questions(book).isEmpty { questions }
            if !kind.safeguards(book).isEmpty { safeguards }
        } trailing: {
            Section {
                NavigationLink("Read the Whole Text") {
                    ScrollView { SourceText(kind.text(draft, day: model.today)).textSelection(.enabled).padding() }
                        .navigationTitle(kind.title).navigationBarTitleDisplayMode(.inline)
                }
                NavigationLink("Change the Wording") { PolicyTextForm(kind: kind, book: $book, keep: keep) }
                Button("Adopt This Policy") { if keep() { confirming = true } }.disabled(!problems.isEmpty)
            } header: {
                Text("The policy")
            } footer: {
                Text(problems.isEmpty ? "Adopting files it as a PDF with today's date." : problems.joined(separator: "\n"))
            }
            Section {
                AddPDFMenu(title: "Add Your Own PDF") { pdf, name in
                    problem = pdf == nil ? AddPDFMenu.problem : nil
                    guard let pdf else { return }
                    if keep() { _ = model.adopt(kind, pdf: pdf, title: name.trimmed.nilIfEmpty ?? kind.title, missing: []) }
                }
            } footer: {
                Text("If you have this policy already. It counts from today.")
            }
            if let problem { Text(problem).foregroundStyle(.red) }
            Section { LabeledContent("Source") { SourceButton(citation: kind.basis) } }
        }
        .myInfo(model)
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .policies) } }
        .onDisappear { keep() }
        .confirmationDialog("Is this what your firm does?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Yes, Adopt It") { adopt() }
        } message: {
            Text(
                kind.missing(book).isEmpty
                    ? "You say that you read all of it, and that it is true."
                    : "You say that you read all of it, and that it is true. It names \(kind.missing(book).count) safeguards as not in place yet.")
        }
    }

    @ViewBuilder private var onFile: some View {
        if let policy = model.records.policies?.current(kind) {
            Section("On file") {
                NavigationLink { PolicyPaperView(model: model, policy: policy, clientId: nil) } label: {
                    LabeledContent(policy.title, value: DayText.text(policy.adoptedOn))
                }
                LabeledContent("Last looked at", value: DayText.text(policy.lastLook))
                Button("I Read It Today, Nothing to Change") { if keep() { change { $0.review(kind, on: model.today) } } }
                    .disabled(policy.lastLook == model.today)
                let earlier = model.records.policies?.earlier(kind) ?? []
                if !earlier.isEmpty {
                    DisclosureGroup("Earlier versions (\(earlier.count))") {
                        ForEach(earlier) { old in
                            NavigationLink { PolicyPaperView(model: model, policy: old, clientId: nil) } label: {
                                Text(DayText.text(old.adoptedOn))
                            }
                        }
                    }
                }
            }
        }
    }

    private var questions: some View {
        Section {
            ForEach(kind.questions(book), id: \.self) { question in
                VStack(alignment: .leading, spacing: 6) {
                    Text(question).font(.subheadline).foregroundStyle(.secondary)
                    TextField("Your answer", text: answer(question), axis: .vertical).lineLimit(1...8)
                    if (book.answers[question] ?? "").isEmpty,
                        let suggestion = PolicyKind.suggestion(for: question, practice: model.records.practice) {
                        Button("Suggestion: \(suggestion)") { book.answers[question] = suggestion }.font(.footnote)
                    }
                }
            }
        } header: {
            Text("Answer these")
        } footer: {
            Text("An answer also goes into the other policies that ask the same.")
        }
    }

    private var safeguards: some View {
        Section {
            ForEach(kind.safeguards(book), id: \.self) { line in
                Toggle(
                    line,
                    isOn: Binding(
                        get: { book.done.contains(line) }, set: { if $0 { book.done.insert(line) } else { book.done.remove(line) } }))
            }
        } header: {
            Text("Is this in place?")
        } footer: {
            Text("Turn on only what is true today. The rest is named in the policy as not in place yet, and stays on your list.")
        }
    }

    private func answer(_ question: String) -> Binding<String> {
        Binding(get: { book.answers[question] ?? "" }, set: { book.answers[question] = $0.isEmpty ? nil : $0 })
    }

    /// Only what is filled in here. What is adopted is changed by the model alone.
    @discardableResult
    private func keep() -> Bool {
        change {
            $0.answers = book.answers
            $0.done = book.done
            $0.texts = book.texts
        }
    }

    @discardableResult
    private func change(_ change: (inout PolicyBook) -> Void) -> Bool {
        var changed = model.records.policies ?? PolicyBook()
        change(&changed)
        guard changed != (model.records.policies ?? PolicyBook()) else { return true }
        return model.save { $0.policies = changed }
    }

    private func adopt() {
        guard let pdf = PolicyPaper.pdf(kind, model: model) else { return problem = "The PDF could not be made." }
        problem = nil
        _ = model.adopt(kind, pdf: pdf, title: kind.title, missing: kind.missing(book))
    }
}

private struct PolicyTextForm: View {
    let kind: PolicyKind
    @Binding var book: PolicyBook
    let keep: () -> Bool
    @State private var confirmingReset = false

    var body: some View {
        Form {
            Section {
                TextEditor(
                    text: Binding(get: { kind.template(book) }, set: { book.texts[kind.rawValue] = $0 == starter ? nil : $0 })
                )
                .frame(minHeight: 420)
            } footer: {
                Text(
                    "A line that starts with # is a heading. {{firm}}, {{practitioner}}, {{address}}, {{phone}}, {{email}} and {{date}} are filled in. "
                        + "[[Text in square brackets]] becomes a question. A line that starts with + is a safeguard to turn on.")
            }
            Button("Go Back to the Starter Text", role: .destructive) { confirmingReset = true }.disabled(book.texts[kind.rawValue] == nil)
        }
        .navigationTitle("Wording")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { _ = keep() }
        .confirmationDialog("Replace your text?", isPresented: $confirmingReset, titleVisibility: .visible) {
            Button("Replace", role: .destructive) { book.texts[kind.rawValue] = nil }
        }
    }

    private var starter: String { kind.template(PolicyBook()) }
}

/// An adopted policy, to read and to give to somebody. For a client, it notes that they got it.
struct PolicyPaperView: View {
    let model: AppModel
    let policy: FirmPolicy
    let clientId: String?
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss

    private var isCurrent: Bool { model.records.policies?.current(policy.kind)?.id == policy.id }

    var body: some View {
        Group {
            if let pdf = model.pdf(ref: policy.fileRef) {
                PDFPreview(data: pdf).ignoresSafeArea(edges: .bottom)
                    .toolbar { ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: pdf, name: policy.title) } }
            } else {
                ContentUnavailableView("This policy could not be opened", systemImage: "doc.badge.exclamationmark")
            }
        }
        .safeAreaInset(edge: .top) {
            if policy.kind.isSensitive {
                Text("Names your devices, providers and gaps. Share it only with somebody who may ask for it.")
                    .font(.footnote).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal).padding(.vertical, 8)
                    .background(.bar)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let clientId {
                Button("The Client Got It") {
                    if model.save({ $0.mark(.privacyNotice, taxpayerId: clientId, on: model.today, id: model.newId()) }) { dismiss() }
                }
                .buttonStyle(.borderedProminent).controlSize(.large).padding()
            }
        }
        .navigationTitle(policy.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if clientId != nil {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            } else {
                ToolbarItem(placement: .secondaryAction) {
                    Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
                }
            }
        }
        .confirmationDialog("Delete this version?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete Version", role: .destructive) {
                if model.save({ $0.policies?.delete(policy.id) }) { dismiss() }
            }
        } message: {
            Text(isCurrent ? "It is the one in force." : "It shows what applied at that time.")
        }
    }
}
