// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// One agreement: its hours, what is still to bill, and its invoices.
struct AgreementView: View {
    let model: AppModel
    let agreementId: String
    @State private var editing = false
    @State private var addingTime = false
    @State private var editingTime: TimeEntry?
    @State private var invoicing = false
    @State private var due = Date().addingTimeInterval(30 * 86_400)
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let agreement = model.records.engagement(agreementId) {
            let hours = model.records.time(engagementId: agreementId)
            let invoices = model.records.invoices(engagementId: agreementId)
            let unbilled = model.records.unbilledCents(engagementId: agreementId)
            ListColumns {
                Section {
                    Text(agreement.feeText)
                    if unbilled > 0 {
                        LabeledContent("Not billed yet", value: Cents.text(unbilled))
                        Button("Make an Invoice", systemImage: "doc.badge.plus") { invoicing = true }
                    }
                    if let problem { Text(problem).foregroundStyle(.red) }
                }
                if !invoices.isEmpty { InvoiceRows(model: model, invoices: invoices) }
            } trailing: {
                Section {
                    ForEach(hours) { entry in
                        Button {
                            if entry.invoiceId == nil { editingTime = entry }
                        } label: {
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.description)
                                    Text(
                                        DayText.text(entry.date) + (entry.invoiceId == nil ? "" : " · Billed")
                                            + (entry.billable ? "" : " · Not billable")
                                    )
                                    .font(.footnote).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(entry.durationHours.formatted()) h").foregroundStyle(.secondary).monospacedDigit()
                            }
                        }
                        .foregroundStyle(.primary)
                        .swipeActions {
                            if entry.invoiceId == nil {
                                Button("Delete", role: .destructive) { model.save { $0.deleteTime(entry.id) } }
                            }
                        }
                    }
                    Button("Add Time", systemImage: "clock") { addingTime = true }
                } header: {
                    Text("Time")
                } footer: {
                    if !hours.isEmpty {
                        Text("\(hours.reduce(0) { $0 + $1.durationHours }.formatted()) hours in all")
                    }
                }
                Section {
                    Button("Delete Agreement", role: .destructive) {
                        if model.save({ try $0.deleteEngagement(agreementId) }) { dismiss() }
                    }
                    .disabled(!invoices.isEmpty)
                } footer: {
                    if !invoices.isEmpty { Text("An agreement with invoices stays.") }
                }
            }
            .myInfo(model)
            .navigationTitle(agreement.description)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // What was billed must keep matching what was agreed.
                if !invoices.contains(where: { $0.status != .void }) {
                    ToolbarItem(placement: .primaryAction) { Button("Edit") { editing = true } }
                }
            }
            .sheet(isPresented: $editing) {
                AgreementForm(model: model, clientId: agreement.taxpayerId, agreement: agreement).presentationSizing(.page)
            }
            .sheet(isPresented: $addingTime) { TimeForm(model: model, agreement: agreement, entry: nil) }
            .sheet(item: $editingTime) { TimeForm(model: model, agreement: agreement, entry: $0) }
            .sheet(isPresented: $invoicing) {
                NavigationStack {
                    Form {
                        LabeledContent("Amount", value: Cents.text(unbilled))
                        DatePicker("Due", selection: $due, in: Date()..., displayedComponents: .date)
                    }
                    .myInfo(model)
                    .navigationTitle("New Invoice")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { invoicing = false } }
                        ToolbarItem(placement: .confirmationAction) { Button("Make Invoice", action: makeInvoice) }
                    }
                }
                .presentationDetents([.medium])
            }
        } else {
            ContentUnavailableView("This agreement was deleted", systemImage: "doc.badge.ellipsis")
        }
    }

    private func makeInvoice() {
        let day = CaseDay.string(from: due, calendar: .current)
        let saved = model.save {
            _ = try $0.issueInvoice(engagementId: agreementId, id: model.newId(), on: model.today, due: day)
        }
        invoicing = false
        problem = saved ? nil : "The invoice was not made."
        model.saveError = nil
    }
}

private struct TimeForm: View {
    let model: AppModel
    let agreement: Engagement
    let entry: TimeEntry?
    @State private var text: String
    @State private var hours: String
    @State private var date: Date
    @State private var billable: Bool
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, agreement: Engagement, entry: TimeEntry?) {
        self.model = model
        self.agreement = agreement
        self.entry = entry
        _text = State(initialValue: entry?.description ?? "")
        _hours = State(initialValue: entry?.durationHours.formatted(.number.grouping(.never)) ?? "")
        _date = State(initialValue: entry.flatMap { CaseDay.date(from: $0.date, calendar: .current) } ?? Date())
        _billable = State(initialValue: entry?.billable ?? true)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("What you did", text: $text, axis: .vertical)
                TextField("Hours, such as 0.25", text: $hours).keyboardType(.decimalPad)
                DatePicker("Day", selection: $date, in: ...Date(), displayedComponents: .date)
                if agreement.pricingType == .hourly { Toggle("Billable", isOn: $billable) }
                if let problem { Text(problem).foregroundStyle(.red) }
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
        }
        if saved { dismiss() }
    }
}
