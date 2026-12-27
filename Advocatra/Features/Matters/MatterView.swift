// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// Where one matter stands, what is due, and what has happened.
struct MatterView: View {
    let model: VaultFlowViewModel
    let matterId: String
    @State private var editing = false
    @State private var taskSheet: TaskSheet?
    @State private var confirmingDelete = false
    @State private var asking = false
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
                FormsSection(model: model, matter: matter)
            } trailing: {
                roadmap(matter)
                ContactLogSection(model: model, matterId: matterId)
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
            .navigationTitle(matter.heading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .matter(matterId)) }
                ToolbarItem(placement: .primaryAction) { Button("Edit") { editing = true } }
            }
            .sheet(isPresented: $editing) {
                MatterForm(model: model, clientId: matter.taxpayerId, matter: matter)
            }
            .sheet(isPresented: $asking) { AskAssistantView(model: model, matterId: matterId) }
            .sheet(item: $taskSheet) { sheet in
                switch sheet {
                case .new: TaskForm(model: model, matterId: matterId, task: nil)
                case let .edit(task): TaskForm(model: model, matterId: matterId, task: task)
                }
            }
            .confirmationDialog("Delete this matter?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete Matter", role: .destructive) {
                    if model.save({ $0.deleteMatter(matterId) }) { dismiss() }
                }
            } message: {
                Text("Its tasks, calls, letters and history go too. Documents stay with the client. This cannot be undone.")
            }
        } else {
            ContentUnavailableView("This matter was deleted", systemImage: "folder.badge.minus")
        }
    }

    private func summary(_ matter: Matter) -> some View {
        Section {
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
            if let docket = matter.taxCourtDetails?.docketNumber { LabeledContent("Docket", value: docket) }
            LabeledContent("Opened", value: DayText.text(matter.openedDate))
            if let closed = matter.closedDate { LabeledContent("Closed", value: DayText.text(closed)) }
            Button("Ask an Assistant", systemImage: "sparkles") { asking = true }
            if let notes = matter.notes { Text(notes).textSelection(.enabled) }
        }
    }

    private var tasks: some View {
        Section("Deadlines and tasks") {
            ForEach(model.records.openTasks(matterId: matterId)) { task in
                HStack {
                    Button("Done", systemImage: "circle") {
                        var done = task
                        done.status = .done
                        model.save { $0.save(done) }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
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
        }
    }

    private func roadmap(_ matter: Matter) -> some View {
        let stops = Roadmap.stops(for: matter.category)
        let here = stops.firstIndex(of: Roadmap.current(of: matter)) ?? 0
        return Section {
            ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                Button {
                    model.save { $0.move(matterId: matterId, to: stop, entryId: model.newId(), at: model.timestamp) }
                } label: {
                    HStack {
                        Image(
                            systemName: index == here ? "largecircle.fill.circle" : index < here ? "circle.fill" : "circle"
                        )
                        .foregroundStyle(index <= here ? Color.accentColor : .secondary)
                        Text(stop.title)
                            .fontWeight(index == here ? .semibold : .regular)
                            .foregroundStyle(index == here ? Color.primary : Color.secondary)
                        Spacer()
                        if index == here, stop.waitingOn != .nobody {
                            Text(stop.waitingOn.rawValue).font(.footnote).foregroundStyle(Color.secondary)
                        }
                    }
                }
                .disabled(matter.status == .closed)
                .accessibilityAddTraits(index == here ? .isSelected : [])
            }
        } header: {
            Text("Roadmap")
        } footer: {
            Text("Tap where the matter stands now. It can skip stops or go back.")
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
    let model: VaultFlowViewModel
    let matterId: String
    let task: CaseTask?
    @State private var title: String
    @State private var hasDate: Bool
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss

    init(model: VaultFlowViewModel, matterId: String, task: CaseTask?) {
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
                    status: task?.status ?? .open, assignedTo: task?.assignedTo, reminderDate: task?.reminderDate))
        }
        if saved { dismiss() }
    }
}
