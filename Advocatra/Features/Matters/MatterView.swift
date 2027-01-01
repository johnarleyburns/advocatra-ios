// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// Where one matter stands, what is due, and what has happened.
struct MatterView: View {
    let model: AppModel
    let matterId: String
    @State private var editing = false
    @State private var taskSheet: TaskSheet?
    @State private var timeSheet: MatterTimeSection.Sheet?
    @State private var confirmingDelete = false
    @State private var asking = false
    /// The matter that goes on from this one.
    @State private var next: String?
    @Environment(\.dismiss) private var dismiss

    private enum TaskSheet: Identifiable {
        case new
        case edit(CaseTask)
        var id: String {
            switch self {
            case .new: "new"
            case let .edit(task): task.id
            }
        }
    }

    var body: some View {
        if let matter = model.records.matter(matterId) {
            ListColumns {
                summary(matter)
                tasks
                if model.records.taxpayer(matter.taxpayerId)?.isStudy == false { MatterTimeSection(model: model, matter: matter, sheet: $timeSheet) }
                FormsSection(model: model, matter: matter)
            } trailing: {
                RoadmapSection(model: model, matter: matter) { next = $0 }
                ConcernsSection(model: model, clientId: matter.taxpayerId, matterId: matterId)
                ContactLogSection(model: model, clientId: matter.taxpayerId, matterId: matterId)
                DocumentsSection(model: model, clientId: matter.taxpayerId, matterId: matterId)
                history
                Section {
                    if matter.status == .closed {
                        Button("Reopen Matter") {
                            model.save { $0.reopen(matterId: matterId, entryId: model.newId(), at: model.timestamp) }
                        }
                    } else {
                        Button("Close Matter") {
                            model.save {
                                $0.close(
                                    matterId: matterId, on: model.today, entryId: model.newId(), at: model.timestamp)
                            }
                        }
                    }
                    Button("Delete Matter", role: .destructive) { confirmingDelete = true }
                }
            }
            .myInfo(model)
            .navigationTitle(matter.heading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .matter(matterId)) }
                ToolbarItem(placement: .primaryAction) { Button("Edit") { editing = true } }
            }
            .navigationDestination(item: $next) { MatterView(model: model, matterId: $0) }
            .sheet(isPresented: $editing) {
                MatterForm(model: model, clientId: matter.taxpayerId, matter: matter).presentationSizing(.page)
            }
            .sheet(isPresented: $asking) {
                AskAssistantView(model: model, matterId: matterId).presentationSizing(.page)
            }
            .sheet(item: $taskSheet) { sheet in
                switch sheet {
                case .new: TaskForm(model: model, matterId: matterId, task: nil)
                case let .edit(task): TaskForm(model: model, matterId: matterId, task: task)
                }
            }
            .sheet(item: $timeSheet) { sheet in
                switch sheet {
                case .add: TimeForm(model: model, agreements: model.records.agreements(matterId: matterId))
                case let .stop(timer): TimeForm(model: model, agreements: model.records.agreements(matterId: matterId), timer: timer)
                case .agreement:
                    AgreementForm(model: model, clientId: matter.taxpayerId, agreement: nil, matterId: matterId).presentationSizing(.page)
                }
            }
            .confirmationDialog("Delete this matter?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete Matter", role: .destructive) {
                    if model.save({ $0.deleteMatter(matterId) }) { dismiss() }
                }
            } message: {
                Text("Its tasks and history go too. Documents, calls, notes and concerns stay with the client. This cannot be undone.")
            }
        } else {
            ContentUnavailableView("This matter was deleted", systemImage: "folder.badge.minus")
        }
    }

    private func summary(_ matter: Matter) -> some View {
        Section("Matter") {
            if let client = model.records.taxpayer(matter.taxpayerId) {
                LabeledContent("Client", value: client.name)
            }
            LabeledContent("Kind", value: matter.category.title)
            LabeledContent("Tax years") {
                if matter.taxYears.isEmpty {
                    Button("Add") { editing = true }
                } else {
                    Text(TaxYears.text(matter.taxYears))
                }
            }
            if let docket = matter.taxCourtDetails?.docketNumber { LabeledContent("Docket") { SourceButton(citation: "Docket \(docket)", title: docket) } }
            LabeledContent("Opened", value: DayText.text(matter.openedDate))
            if let closed = matter.closedDate { LabeledContent("Closed", value: DayText.text(closed)) }
            Button("Ask an Assistant", systemImage: "sparkles") { asking = true }
            if let notes = matter.notes { SourceText(notes).textSelection(.enabled) }
        }
    }

    private var tasks: some View {
        Section("Deadlines and tasks") {
            ForEach(model.records.openTasks(matterId: matterId)) { task in
                HStack {
                    Button {
                        var done = task
                        done.status = .done
                        model.save { $0.save(done) }
                    } label: {
                        // 44 points is the least that Apple asks for. The circle stays where it was.
                        Image(systemName: "circle").frame(width: 44, height: 44, alignment: .leading).contentShape(.rect)
                    }
                    .buttonStyle(.borderless)
                    .padding(.trailing, -16)
                    .accessibilityLabel("Done: \(task.title)")
                    Button {
                        taskSheet = .edit(task)
                    } label: {
                        TaskLabel(task: task, today: model.today)
                    }
                    .foregroundStyle(.primary)
                }
                .swipeActions {
                    Button("Delete", role: .destructive) { model.save { $0.deleteTask(task.id) } }
                }
            }
            Button("Add a Deadline or Task", systemImage: "plus") { taskSheet = .new }
            let done = model.records.doneTasks(matterId: matterId)
            if !done.isEmpty {
                DisclosureGroup("Done (\(done.count))") {
                    ForEach(done) { task in
                        LabeledContent {
                            Button("Reopen") { model.save { $0.reopenTask(task.id) } }.buttonStyle(.borderless)
                                .accessibilityLabel("Reopen: \(task.title)")
                        } label: {
                            Text(task.title)
                            if let due = task.dueDate { Text(DayText.text(due)).foregroundStyle(Color.quiet) }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var history: some View {
        let entries = model.records.activity(matterId: matterId)
        if !entries.isEmpty {
            Section("History") {
                ForEach(entries) { entry in
                    LabeledContent(entry.description) {
                        Text(Self.day(entry.timestamp))
                    }
                    .font(.footnote)
                }
            }
        }
    }

    private static func day(_ timestamp: String) -> String {
        ISO8601DateFormatter().date(from: timestamp)?.formatted(date: .abbreviated, time: .shortened) ?? timestamp
    }
}

struct TaskForm: View {
    let model: AppModel
    let matterId: String
    let task: CaseTask?
    @State private var title: String
    @State private var hasDate: Bool
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, matterId: String, task: CaseTask?) {
        self.model = model
        self.matterId = matterId
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _hasDate = State(initialValue: task == nil || task?.dueDate != nil)
        _date = State(
            initialValue: task?.dueDate.flatMap { CaseDay.date(from: $0, calendar: .current) } ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("What has to happen", text: $title, axis: .vertical)
                Section {
                    Toggle("Due date", isOn: $hasDate)
                    if hasDate { DatePicker("Due", selection: $date, displayedComponents: .date) }
                } footer: {
                    Text("Take the date from the letter itself. Advocatra does not work out legal deadlines.")
                }
            }
            .myInfo(model)
            .navigationTitle(task == nil ? "New Task" : "Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(title.trimmed.isEmpty)
                }
            }
        }
    }

    private func save() {
        let saved = model.save { records in
            records.save(
                try CaseTask(
                    id: task?.id ?? model.newId(), matterId: matterId, title: title.trimmed,
                    dueDate: hasDate ? CaseDay.string(from: date, calendar: .current) : nil,
                    status: task?.status ?? .open, assignedTo: task?.assignedTo, reminderDate: task?.reminderDate,
                    concernId: task?.concernId))
        }
        if saved { dismiss() }
    }
}
