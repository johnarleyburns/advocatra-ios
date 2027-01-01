// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// What is due next, and every client with where their matters stand.
struct HomeView: View {
    @Bindable var model: AppModel
    @State private var search = ""
    @State private var addingClient = false
    @State private var showingSettings = false
    @State private var showingCAF = false
    @State private var path = NavigationPath()
    /// Said outright: `automatic` puts the client list away on an upright iPad.
    @State private var columns = NavigationSplitViewVisibility.all
    @State private var width: CGFloat = 0
    @Environment(\.horizontalSizeClass) private var widthClass

    /// Clients on the left, what they lead to on the right. On an upright iPad mini (744 points) the list would lie over
    /// the page instead of beside it, so there each page has the whole screen. The next iPad up has 820.
    private var isWide: Bool { widthClass == .regular && width >= 800 }

    var body: some View {
        // Not a Group: a sheet has to outlive the change from one layout to the other.
        ZStack {
            // Nothing before the width is known: a change of layout would start the page over.
            if width == 0 {
                Color.clear
            } else if isWide {
                NavigationSplitView(columnVisibility: $columns) {
                    front.navigationSplitViewColumnWidth(min: 300, ideal: 350, max: 420)
                } detail: {
                    NavigationStack(path: $path) { destinations(PracticeRoadmapView(model: model)) }
                }
                .navigationSplitViewStyle(.balanced)
                .environment(\.clientList, $columns)
            } else {
                NavigationStack(path: $path) { destinations(front) }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .sheet(isPresented: $showingSettings) { SettingsView(model: model).presentationSizing(.page) }
        .sheet(isPresented: $showingCAF) {
            NavigationStack {
                CAFNumberGuide(model: model)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showingCAF = false } } }
            }
            .presentationSizing(.page)
        }
        .sheet(isPresented: $addingClient) {
            // Straight on to the client, where the next step is to add a matter.
            ClientForm(model: model, client: nil) { open(ClientRoute(id: $0)) }
                .presentationSizing(.page)
        }
        .sheet(item: Binding(get: { model.arrived }, set: { model.arrived = $0 })) {
            ArrivedDocumentView(model: model, document: $0).presentationSizing(.page)
        }
        // Over whatever is open: an alert of this page would stay hidden behind a sheet, and nobody would know that nothing was saved.
        .onChange(of: model.saveError, initial: true) { _, problem in
            guard let problem else { return }
            FrontScreen.tell("Not saved", problem) { model.saveError = nil }
        }
    }

    private func destinations(_ root: some View) -> some View {
        root
            .navigationDestination(for: ClientRoute.self) { ClientView(model: model, clientId: $0.id) }
            .navigationDestination(for: MatterRoute.self) { MatterView(model: model, matterId: $0.id) }
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .roadmap: PracticeRoadmapView(model: model)
                case .tasks: AllTasksView(model: model)
                case .unpaid: UnpaidView(model: model)
                case .education: EducationView(model: model)
                case .duties: Circular230View(model: model)
                }
            }
            #if DEBUG
            .demoScreen(model: model, path: $path)
            #endif
    }

    /// From the front page, so beside it nothing is left of what was open before.
    private func open(_ route: some Hashable) {
        if isWide {
            path = NavigationPath()
            // It is what stands there when nothing else is open.
            if route as? HomeRoute == .roadmap { return }
        }
        path.append(route)
    }

    /// A row that leads somewhere: a push on a phone, the right side on a wide screen.
    @ViewBuilder private func link(_ route: some Hashable, @ViewBuilder label: () -> some View) -> some View {
        if isWide {
            Button { open(route) } label: { label().frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) }
                .foregroundStyle(.primary)
        } else {
            NavigationLink(value: route, label: label)
        }
    }

    private var front: some View {
        List {
            if search.isEmpty {
                if let reminder = model.backupReminder {
                    Section {
                        Button {
                            showingSettings = true
                        } label: {
                            Label(reminder, systemImage: "externaldrive.badge.exclamationmark")
                        }
                    } footer: {
                        Text("This device holds the only copy of what has changed until there is a backup.")
                    }
                }
                ForEach(SetupReminder.due(model.records.practice)) { reminder in
                    Section {
                        Button { showingCAF = true } label: { Label(reminder.title, systemImage: "person.text.rectangle") }
                        Button("Dismiss This Reminder") { model.save { $0.practice.dismiss(reminder) } }.font(.subheadline)
                    } footer: {
                        Text(reminder.about)
                    }
                }
                // Only while one runs, so that it is not forgotten.
                if let timer = model.records.billing.timer, let matter = model.records.matter(timer.matterId) {
                    Section("Timer") {
                        link(MatterRoute(id: matter.id)) {
                            LabeledContent {
                                Text(timer.start, style: .timer).monospacedDigit()
                            } label: {
                                Text(model.records.taxpayer(matter.taxpayerId)?.name ?? "")
                                Text(matter.heading)
                            }
                        }
                    }
                }
                roadmap
                deadlines
                duties
                education
                let owed = model.records.outstandingCents()
                if owed > 0 {
                    link(HomeRoute.unpaid) {
                        LabeledContent("Unpaid invoices", value: Cents.text(owed))
                    }
                }
            }
            clients
            sources
        }
        .overlay {
            if model.records.taxpayers.isEmpty {
                ContentUnavailableView {
                    Label("No clients yet", systemImage: "person.crop.circle.badge.plus")
                } description: {
                    Text("Add a client, then open a matter for a return or an IRS case.")
                } actions: {
                    Button("Add a Client") { addingClient = true }.mainAction()
                }
            }
        }
        .navigationTitle("Advocatra")
        .searchable(text: $search, prompt: "Clients and matters")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if model.hasAppLock { Button("Lock", systemImage: "lock") { model.lock() } }
            }
            ToolbarItem(placement: .topBarLeading) {
                Button("Settings", systemImage: "gearshape") { showingSettings = true }
            }
            // Beside the front page, what is open has it.
            if !isWide { ToolbarItem(placement: .topBarTrailing) { MyInfoButton(model: model) } }
            ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .home) }
            ToolbarItem(placement: .primaryAction) {
                Button("Add a Client", systemImage: "plus") { addingClient = true }
            }
        }
    }

    @ViewBuilder private var roadmap: some View {
        if !model.records.clients(matching: "").isEmpty {
            let board = model.records.roadmapBoard()
            Section {
                link(HomeRoute.roadmap) { RoadmapOverview(board: board) }
            } header: {
                Text("Roadmap")
            } footer: {
                if !board.withoutMatter.isEmpty {
                    Text(
                        board.withoutMatter.count == 1
                            ? "1 client has no open matter, so they are not on it."
                            : "\(board.withoutMatter.count) clients have no open matter, so they are not on it.")
                }
            }
        }
    }

    @ViewBuilder private var deadlines: some View {
        let tasks = model.records.openTasks()
        if !tasks.isEmpty {
            Section("Next") {
                ForEach(tasks.prefix(5)) { task in
                    link(MatterRoute(id: task.matterId)) {
                        TaskLabel(task: task, today: model.today, context: context(of: task))
                    }
                }
                if tasks.count > 5 {
                    link(HomeRoute.tasks) { Text("All \(tasks.count) deadlines and tasks") }
                }
            }
        }
    }

    @ViewBuilder private var duties: some View {
        if !model.records.clients(matching: "").isEmpty {
            let findings = Circular230.findings(in: model.records, today: model.today)
            let urgent = findings.count { $0.isUrgent }
            Section("Circular 230") {
                link(HomeRoute.duties) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label {
                            Text(findings.isEmpty ? "Nothing to do" : findings.count == 1 ? "1 thing to look at" : "\(findings.count) things to look at")
                        } icon: {
                            Image(systemName: findings.isEmpty ? "checkmark.seal.fill" : "checklist")
                                .foregroundStyle(findings.isEmpty ? Color.good : urgent > 0 ? .attention : .accentColor)
                        }
                        if urgent > 0 { Text("\(urgent) to do first").font(.footnote).foregroundStyle(Color.attention) }
                    }
                }
            }
        }
    }

    /// Below the clients that match, what the words mean as a form, a section or a case.
    @ViewBuilder private var sources: some View {
        if !search.isEmpty, search.contains(where: \.isNumber) || model.records.clients(matching: search).isEmpty {
            let found = LawSources.lookUp(search).prefix(6)
            if !found.isEmpty { Section("Forms, law and cases") { ForEach(found) { SourceRow(source: $0) } } }
        }
    }

    @ViewBuilder private var education: some View {
        if model.records.education != nil || model.records.practice.designation == .enrolledAgent {
            Section("Continuing Education") {
                link(HomeRoute.education) {
                    if let status = model.records.education?.status(today: model.today) {
                        CEStandingLabel(status: status, today: model.today)
                    } else {
                        Label("Track your hours and renewal", systemImage: "graduationcap")
                    }
                }
            }
        }
    }

    @ViewBuilder private var clients: some View {
        let found = model.records.clients(matching: search)
        let study = model.records.studyClients(matching: search)
        if !found.isEmpty {
            Section("Clients") { rows(found) }
        }
        if !study.isEmpty {
            Section {
                rows(study)
            } header: {
                Label("Study", systemImage: "graduationcap")
            }
        }
        if found.isEmpty, study.isEmpty, !search.isEmpty {
            ContentUnavailableView.search(text: search)
        }
    }

    private func rows(_ clients: [Taxpayer]) -> some View {
        ForEach(clients) { client in
            link(ClientRoute(id: client.id)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(client.name).font(.headline)
                    ForEach(model.records.matters(taxpayerId: client.id).filter { $0.status != .closed }) {
                        StandingLabel(matter: $0)
                    }
                    if model.records.matters(taxpayerId: client.id).isEmpty {
                        Text("No matter yet").font(.footnote).foregroundStyle(Color.quiet)
                    }
                }
            }
        }
    }

    private func context(of task: CaseTask) -> String? {
        model.records.matter(task.matterId).flatMap { model.records.taxpayer($0.taxpayerId)?.name }
    }
}

enum HomeRoute: Hashable { case roadmap, tasks, unpaid, education, duties }
struct ClientRoute: Hashable { let id: String }
struct MatterRoute: Hashable { let id: String }

/// "Form 1040 2026: Gathering documents", with who acts next.
struct StandingLabel: View {
    let matter: Matter

    var body: some View {
        let stop = Roadmap.current(of: matter)
        VStack(alignment: .leading, spacing: 1) {
            Text(matter.heading).font(.subheadline)
            Text(
                matter.status == .closed
                    ? "Closed"
                    : stop.waitingOn == .nobody ? stop.title : "\(stop.title) · \(stop.waitingOn.rawValue)"
            )
            .font(.footnote)
            .foregroundStyle(matter.status != .closed && stop.waitingOn == .me ? Color.accentColor : Color.quiet)
        }
    }
}

struct TaskLabel: View {
    let task: CaseTask
    let today: String
    var context: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(task.title)
            HStack(spacing: 6) {
                if let due = task.dueDate {
                    Text(DueText.text(due, today: today))
                        .foregroundStyle(isTaskOverdue(task, today: today) ? Color.problem : Color.quiet)
                }
                if let context { Text(context).foregroundStyle(Color.quiet) }
            }
            .font(.footnote)
        }
    }
}

enum DueText {
    static func text(_ day: String, today: String) -> String {
        guard let days = CaseDay.days(from: today, to: day) else { return day }
        switch days {
        case ..<0: return days == -1 ? "1 day overdue" : "\(-days) days overdue"
        case 0: return "Due today"
        case 1: return "Due tomorrow"
        case 2...14: return "Due in \(days) days"
        default: return "Due \(DayText.text(day))"
        }
    }
}

enum DayText {
    static func text(_ day: String) -> String {
        CaseDay.date(from: day, calendar: .current)?.formatted(date: .abbreviated, time: .omitted) ?? day
    }
}

struct AllTasksView: View {
    let model: AppModel

    var body: some View {
        List(model.records.openTasks()) { task in
            NavigationLink(value: MatterRoute(id: task.matterId)) {
                TaskLabel(
                    task: task, today: model.today,
                    context: model.records.matter(task.matterId)
                        .flatMap { model.records.taxpayer($0.taxpayerId)?.name })
            }
        }
        .myInfo(model)
        .navigationTitle("Deadlines and Tasks")
    }
}
