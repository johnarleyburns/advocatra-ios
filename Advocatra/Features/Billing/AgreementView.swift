// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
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
                    if let problem { ProblemText(problem) }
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
                                    .font(.footnote).foregroundStyle(Color.quiet)
                                }
                                Spacer()
                                Text("\(entry.durationHours.formatted()) h").foregroundStyle(Color.quiet).monospacedDigit()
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
            .sheet(isPresented: $addingTime) { TimeForm(model: model, agreements: [agreement]) }
            .sheet(item: $editingTime) { TimeForm(model: model, agreements: [agreement], entry: $0) }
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
