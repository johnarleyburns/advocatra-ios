// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import SwiftUI

/// What was said and written, of a client or of one matter, and what is made from it.
struct ContactLogSection: View {
    let model: AppModel
    let clientId: String
    let matterId: String?
    @State private var adding = false
    @State private var editing: Correspondence?
    @State private var showsAll = false

    private static let few = 5

    var body: some View {
        let contacts =
            matterId.map { model.records.correspondence(matterId: $0) } ?? model.records.correspondence(taxpayerId: clientId)
        Section("Client binder") {
            Button("Log a Call, Email or Note", systemImage: "plus") { adding = true }
            ForEach(showsAll ? contacts : Array(contacts.prefix(Self.few))) { contact in
                Button {
                    editing = contact
                } label: {
                    ContactLabel(contact: contact)
                }
                .swipeActions {
                    Button("Delete", role: .destructive) { model.save { $0.deleteCorrespondence(contact.id) } }
                }
            }
            if contacts.count > Self.few, !showsAll {
                Button("Show All \(contacts.count)") { showsAll = true }
            }
            NavigationLink {
                BinderView(model: model, clientId: clientId, matterId: matterId)
            } label: {
                Label("Show or Export the Binder", systemImage: "books.vertical")
            }
            if let matterId {
                NavigationLink {
                    ActivityReportView(model: model, matterId: matterId)
                } label: {
                    Label("Activity Report", systemImage: "doc.text")
                }
            }
        }
        .sheet(isPresented: $adding) {
            ContactForm(model: model, clientId: clientId, matterId: matterId, contact: nil).presentationSizing(.page)
        }
        .sheet(item: $editing) {
            ContactForm(model: model, clientId: clientId, matterId: matterId, contact: $0).presentationSizing(.page)
        }
    }
}

private struct ContactLabel: View {
    let contact: Correspondence

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(contact.summary).foregroundStyle(Color.primary).lineLimit(3)
            Text(
                [contact.title, DayText.text(contact.date), contact.time.flatMap(ClockTime.american), contact.party].compactMap(\.self)
                    .joined(separator: " · ")
            )
            .font(.footnote).foregroundStyle(Color.secondary)
            if contact.isKeptPrivate || !contact.relatedDocumentIds.isEmpty || !contact.asked.isEmpty {
                HStack(spacing: 12) {
                    if contact.isKeptPrivate { Label("Private", systemImage: "eye.slash") }
                    if !contact.relatedDocumentIds.isEmpty { Label("\(contact.relatedDocumentIds.count)", systemImage: "paperclip") }
                    if !contact.asked.isEmpty { Label("\(contact.asked.count)", systemImage: "questionmark.bubble") }
                }
                .font(.footnote).foregroundStyle(Color.secondary)
            }
        }
    }
}

/// The switch for what must not reach an outsider.
struct PrivateSection: View {
    @Binding var isPrivate: Bool

    var body: some View {
        Section {
            Toggle("Private", isOn: $isPrivate)
        } footer: {
            Text("Left out of anything made for the IRS or others, such as advice to your client that may be privileged.")
        }
    }
}

struct ContactForm: View {
    let model: AppModel
    let clientId: String
    let contact: Correspondence?
    private let onSaved: () -> Void
    @State private var matterId: String?
    @State private var method: CorrespondenceMethod
    @State private var direction: CorrespondenceDirection
    @State private var date: Date
    @State private var role: ContactRole
    @State private var party: String
    @State private var summary: String
    @State private var questions: [Row]
    @State private var attached: [String]
    /// Not on disk until this is saved.
    @State private var papers: [IncomingDocument]
    @State private var isPrivate: Bool
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    private struct Row: Identifiable {
        let id = UUID()
        var question = ""
        var answer = ""
    }

    init(
        model: AppModel, clientId: String, matterId: String?, contact: Correspondence?, paper: IncomingDocument? = nil,
        onSaved: @escaping () -> Void = {}
    ) {
        self.model = model
        self.clientId = clientId
        self.contact = contact
        self.onSaved = onSaved
        let open = model.records.matters(taxpayerId: clientId).filter { $0.status != .closed }
        // With one open matter there is nothing to choose.
        _matterId = State(initialValue: contact.map(\.matterId) ?? matterId ?? (open.count == 1 ? open[0].id : nil))
        _method = State(initialValue: contact?.method ?? (paper == nil ? .phone : .email))
        _direction = State(initialValue: contact?.direction ?? (paper == nil ? .outbound : .inbound))
        _date = State(initialValue: contact.flatMap { ClockTime.date(day: $0.date, time: $0.time, calendar: .current) } ?? Date())
        _role = State(initialValue: contact?.role ?? .client)
        _party = State(initialValue: contact?.party ?? "")
        _summary = State(initialValue: contact?.summary ?? "")
        _questions = State(initialValue: contact?.asked.map { Row(question: $0.question, answer: $0.answer) } ?? [])
        _attached = State(initialValue: contact?.relatedDocumentIds ?? [])
        _papers = State(initialValue: paper.map { [$0] } ?? [])
        _isPrivate = State(initialValue: contact?.isKeptPrivate ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Kind", selection: $method) {
                        ForEach(CorrespondenceMethod.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    if method.hasDirection {
                        Picker("Direction", selection: $direction) {
                            Text("From me").tag(CorrespondenceDirection.outbound)
                            Text("To me").tag(CorrespondenceDirection.inbound)
                        }
                        .pickerStyle(.segmented)
                    }
                    DatePicker("When", selection: $date)
                    Picker("Matter", selection: $matterId) {
                        Text("None").tag(String?.none)
                        ForEach(model.records.matters(taxpayerId: clientId)) { Text($0.heading).tag(Optional($0.id)) }
                    }
                }
                if method != .note {
                    Section {
                        Picker("With", selection: $role) {
                            ForEach(ContactRole.allCases, id: \.self) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        TextField(role == .irs ? "Name and ID number" : "Name", text: $party)
                    } header: {
                        Text("With whom")
                    } footer: {
                        if role == .irs { Text("IRS employees give their name and ID number when you ask.") }
                    }
                }
                Section {
                    TextField(placeholder, text: $summary, axis: .vertical).lineLimit(4...20)
                    if method == .email {
                        PasteButton(payloadType: String.self) { texts in
                            Task { @MainActor in summary = ([summary.trimmed] + texts).filter { !$0.isEmpty }.joined(separator: "\n") }
                        }
                    }
                } header: {
                    Text(method == .note ? "Note" : "What was said or sent")
                }
                asked
                attachments
                PrivateSection(isPrivate: $isPrivate)
                if let problem { Text(problem).foregroundStyle(.red) }
            }
            .myInfo(model)
            .navigationTitle(contact == nil ? "Log for the Binder" : "Edit")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(!papers.isEmpty || contact == nil && !summary.trimmed.isEmpty)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(summary.trimmed.isEmpty)
                }
            }
        }
    }

    private var placeholder: String {
        switch method {
        case .note: "What you want on file"
        case .email: "What it says. You can paste the whole email."
        default: "What was said, agreed or promised"
        }
    }

    private var asked: some View {
        Section {
            ForEach($questions) { $row in
                VStack(alignment: .leading) {
                    TextField("Question you asked", text: $row.question, axis: .vertical).font(.headline)
                    TextField("Their answer", text: $row.answer, axis: .vertical)
                }
            }
            .onDelete { questions.remove(atOffsets: $0) }
            Button("Add a Question", systemImage: "plus") { questions.append(Row()) }
        } header: {
            Text("Questions and answers")
        }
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
            // Only the tie to this entry goes. The document stays with the client.
            .onDelete { attached.remove(atOffsets: $0) }
            ForEach($papers) { $paper in
                HStack {
                    Image(systemName: "paperclip").foregroundStyle(.secondary)
                    TextField("Name of the attachment", text: $paper.name)
                }
            }
            .onDelete { papers.remove(atOffsets: $0) }
            AddPDFMenu(title: "Attach an Email or Paper") { pdf, name in
                problem = pdf == nil ? AddPDFMenu.problem : nil
                if let pdf { papers.append(IncomingDocument(pdf: pdf, name: name)) }
            }
            let filed = model.records.documents(taxpayerId: clientId).filter { !attached.contains($0.id) }
            if !filed.isEmpty {
                Menu("Attach One Already Filed", systemImage: "folder") {
                    ForEach(filed) { document in Button(document.description) { attached.append(document.id) } }
                }
            }
        }
    }

    private func save() {
        do {
            let entry = try Correspondence(
                id: contact?.id ?? model.newId(), matterId: matterId, direction: method.hasDirection ? direction : .outbound,
                method: method, date: CaseDay.string(from: date, calendar: .current), summary: summary.trimmed,
                relatedDocumentIds: attached, party: method == .note ? nil : party.trimmed.nilIfEmpty, taxpayerId: clientId,
                time: ClockTime.string(from: date, calendar: .current), role: method == .note ? nil : role,
                questions: questions.map { AskedQuestion(question: $0.question.trimmed, answer: $0.answer.trimmed) }
                    .filter { !$0.question.isEmpty || !$0.answer.isEmpty },
                isPrivate: isPrivate, recordedAt: contact == nil ? model.timestamp : contact?.recordedAt,
                changedAt: contact == nil ? nil : model.timestamp)
            if model.save(entry, clientId: clientId, attaching: papers) {
                onSaved()
                dismiss()
            } else {
                // The front page's alert cannot show over this sheet.
                problem = model.saveError
                model.saveError = nil
            }
        } catch {
            problem = "Write down what was said or sent."
        }
    }
}

private struct ActivityReportView: View {
    let model: AppModel
    let matterId: String

    var body: some View {
        let pdf = ActivityReport.text(for: matterId, in: model.records, on: model.today, calendar: .current)
            .flatMap { LetterRenderer.pdf(text: $0, signers: [], title: "Activity report") }
        Group {
            if let pdf {
                PDFPreview(data: pdf)
            } else {
                ContentUnavailableView("The report could not be made", systemImage: "doc")
            }
        }
        .myInfo(model)
        .navigationTitle("Activity Report")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let pdf {
                ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: pdf, name: "Activity report") }
            }
        }
    }
}
