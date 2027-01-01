// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// What was done, for how long, and on which fee agreement.
struct TimeForm: View {
    let model: AppModel
    /// Where the time can go. The first is suggested.
    let agreements: [Engagement]
    let entry: TimeEntry?
    /// It ends when this is saved. Cancelled, it runs on.
    let timer: WorkTimer?
    @State private var agreementId: String
    @State private var text: String
    @State private var hours: String
    @State private var date: Date
    @State private var billable: Bool
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, agreements: [Engagement], entry: TimeEntry? = nil, timer: WorkTimer? = nil) {
        self.model = model
        self.agreements = agreements
        self.entry = entry
        self.timer = timer
        _agreementId = State(initialValue: entry?.engagementId ?? agreements.first?.id ?? "")
        _text = State(initialValue: entry?.description ?? "")
        _hours = State(
            initialValue: (entry?.durationHours ?? timer?.hours(at: Date()))?.formatted(.number.grouping(.never)) ?? "")
        _date = State(initialValue: entry.flatMap { CaseDay.date(from: $0.date, calendar: .current) } ?? timer?.start ?? Date())
        _billable = State(initialValue: entry?.billable ?? true)
    }

    private var agreement: Engagement? { agreements.first { $0.id == agreementId } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What you did", text: $text, axis: .vertical)
                    TextField("Hours, such as 0.25", text: $hours).keyboardType(.decimalPad)
                    DatePicker("Day", selection: $date, in: ...Date(), displayedComponents: .date)
                    if agreement?.pricingType == .hourly { Toggle("Billable", isOn: $billable) }
                    if agreements.count > 1 {
                        Picker("Fee agreement", selection: $agreementId) {
                            ForEach(agreements) { Text($0.description).tag($0.id) }
                        }
                    }
                    if let problem { ProblemText(problem) }
                } footer: {
                    if timer != nil { Text("The hours are from the timer. Change them if you took a break. Cancel lets the timer run on.") }
                }
            }
            .myInfo(model)
            .navigationTitle(entry == nil ? "Add Time" : "Edit Time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(text.trimmed.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard let agreement else {
            problem = "Choose a fee agreement."
            return
        }
        guard let amount = Double(hours.trimmed.replacingOccurrences(of: ",", with: ".")), amount > 0, amount <= 24
        else {
            problem = "Write the hours like 1.5, up to 24."
            return
        }
        let saved = model.save {
            $0.save(
                try TimeEntry(
                    id: entry?.id ?? model.newId(), engagementId: agreement.id,
                    date: CaseDay.string(from: date, calendar: .current), durationHours: amount,
                    description: text.trimmed, billable: billable,
                    rateAtEntryCentsPerHour: entry?.rateAtEntryCentsPerHour ?? agreement.hourlyRateCentsPerHour ?? 0))
            if timer != nil { $0.stopTimer() }
        }
        if saved { dismiss() }
    }
}

/// Time on a matter, without going through its fee agreement first.
struct MatterTimeSection: View {
    let model: AppModel
    let matter: Matter
    @State private var adding = false
    /// As it was when he tapped Stop, so that the form does not count on.
    @State private var stopped: Stopped?
    @State private var agreeing = false
    @State private var discarding = false

    private struct Stopped: Identifiable {
        let timer: WorkTimer
        var id: Int { timer.startedAt }
    }

    var body: some View {
        let agreements = model.records.agreements(matterId: matter.id)
        let running = model.records.billing.timer
        let isMine = running?.matterId == matter.id
        Section {
            if let running, isMine {
                LabeledContent("Timer") { Text(running.start, style: .timer).monospacedDigit() }
                if !agreements.isEmpty {
                    Button("Stop and Add the Time", systemImage: "stop.circle") { stopped = Stopped(timer: running) }
                }
                Button("Discard the Timer", systemImage: "trash", role: .destructive) { discarding = true }
            }
            if agreements.isEmpty {
                Button("New Fee Agreement", systemImage: "plus") { agreeing = true }
            } else {
                if !isMine {
                    Button("Start Timer", systemImage: "timer") {
                        model.save { $0.startTimer(matterId: matter.id, at: Date()) }
                    }
                    .disabled(running != nil)
                }
                Button("Add Time", systemImage: "clock") { adding = true }
                let hours = model.records.hours(matterId: matter.id)
                if hours > 0 { LabeledContent("So far", value: "\(hours.formatted()) h") }
            }
        } header: {
            Text("Time")
        } footer: {
            if agreements.isEmpty {
                Text("Time goes on a fee agreement, and this matter has none yet.")
            } else if let running, !isMine, let other = model.records.matter(running.matterId) {
                Text("A timer is running for \(model.records.taxpayer(other.taxpayerId)?.name ?? ""), \(other.heading). Stop that one first.")
            }
        }
        .sheet(isPresented: $adding) { TimeForm(model: model, agreements: agreements) }
        .sheet(item: $stopped) { TimeForm(model: model, agreements: agreements, timer: $0.timer) }
        .sheet(isPresented: $agreeing) {
            AgreementForm(model: model, clientId: matter.taxpayerId, agreement: nil, matterId: matter.id).presentationSizing(.page)
        }
        .confirmationDialog("Discard the timer?", isPresented: $discarding, titleVisibility: .visible) {
            Button("Discard the Timer", role: .destructive) { model.save { $0.stopTimer() } }
        } message: {
            Text("Its time is not added anywhere.")
        }
    }
}
