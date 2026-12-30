// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import AdvocatraViews
import SwiftUI

struct InvoiceRows: View {
    let model: AppModel
    let invoices: [Invoice]
    var showsClient = false

    var body: some View {
        Section("Invoices") {
            ForEach(invoices) { invoice in
                let state = model.records.state(of: invoice, today: model.today)
                NavigationLink {
                    InvoiceView(model: model, invoiceId: invoice.id)
                } label: {
                    LabeledContent {
                        VStack(alignment: .trailing) {
                            Text(Cents.text(invoiceSubtotalCents(invoice)))
                            Text(state.rawValue).font(.footnote)
                                .foregroundStyle(state == .overdue ? Color.problem : Color.quiet)
                        }
                    } label: {
                        Text(showsClient ? model.records.taxpayer(invoice.taxpayerId)?.name ?? "" : "Invoice \(String(invoice.invoiceNumber))")
                        Text(showsClient ? "Invoice \(String(invoice.invoiceNumber))" : DayText.text(invoice.issueDate))
                            .foregroundStyle(Color.quiet)
                    }
                }
            }
        }
    }
}

struct UnpaidView: View {
    let model: AppModel

    var body: some View {
        List {
            LabeledContent("Owed to you", value: Cents.text(model.records.outstandingCents())).font(.headline)
            InvoiceRows(
                model: model, invoices: model.records.invoices().filter { model.records.outstandingCents($0) > 0 },
                showsClient: true)
        }
        .myInfo(model)
        .navigationTitle("Unpaid")
    }
}

struct InvoiceView: View {
    let model: AppModel
    let invoiceId: String
    @State private var paying = false
    @State private var confirmingVoid = false
    @State private var width: CGFloat = 0

    /// Room for the rows and the paper side by side.
    private var isWide: Bool { width >= 740 }
    /// Under the rows, a letter-size page shows from top to bottom.
    private var paperHeight: CGFloat { max(460, (width - 72) * 11 / 8.5) }

    var body: some View {
        if let invoice = model.records.invoice(invoiceId),
            let client = model.records.taxpayer(invoice.taxpayerId)
        {
            let state = model.records.state(of: invoice, today: model.today)
            let payments = model.records.payments(invoiceId: invoiceId)
            let left = model.records.outstandingCents(invoice)
            let pdf = InvoiceRenderer.pdf(
                invoice: invoice, payments: payments, client: client, practice: model.records.practice)
            HStack(spacing: 0) {
                List {
                    Section {
                        LabeledContent("Status", value: state.rawValue)
                        LabeledContent("Total", value: Cents.text(invoiceSubtotalCents(invoice)))
                        if state != .void { LabeledContent("Left to pay", value: Cents.text(left)) }
                        LabeledContent("Due", value: DayText.text(invoice.dueDate))
                    }
                    if state != .void {
                        Section("Payments") {
                            ForEach(payments) { payment in
                                LabeledContent {
                                    Text(Cents.text(payment.amountCents))
                                } label: {
                                    Text(payment.method.title)
                                    Text([DayText.text(payment.date), payment.reference].compactMap(\.self).joined(separator: " · "))
                                        .foregroundStyle(Color.quiet)
                                }
                                .swipeActions {
                                    Button("Delete", role: .destructive) { model.save { $0.deletePayment(payment.id) } }
                                }
                            }
                            if left > 0 { Button("Record a Payment", systemImage: "plus") { paying = true } }
                        }
                        if model.records.mayNeedForm8300(taxpayerId: client.id, today: model.today) {
                            Section {
                                Label("Check whether Form 8300 is due", systemImage: "exclamationmark.triangle")
                            } footer: {
                                // IRS, Instructions for Form 8300 and Publication 1544.
                                Text(
                                    "This client paid more than $10,000 in cash within 12 months. If the payments are "
                                        + "related, Form 8300 is due within 15 days of the payment that passed $10,000.")
                            }
                        }
                    }
                    if let pdf, !isWide {
                        Section { PDFPreview(data: pdf).frame(height: paperHeight) }
                    }
                    if state == .open || state == .overdue, payments.isEmpty {
                        Button("Void This Invoice", role: .destructive) { confirmingVoid = true }
                    }
                }
                .frame(maxWidth: isWide ? min(400, width * 0.42) : .infinity)
                if let pdf, isWide { PDFPreview(data: pdf) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .myInfo(model)
            .navigationTitle("Invoice \(String(invoice.invoiceNumber))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let pdf {
                    ToolbarItem(placement: .primaryAction) {
                        SharePDFButton(pdf: pdf, name: "Invoice \(invoice.invoiceNumber)")
                    }
                }
            }
            .sheet(isPresented: $paying) { PaymentForm(model: model, invoice: invoice, left: left) }
            .confirmationDialog("Void this invoice?", isPresented: $confirmingVoid, titleVisibility: .visible) {
                Button("Void Invoice", role: .destructive) { model.save { try $0.void(invoiceId: invoiceId) } }
            } message: {
                Text("Its work can be billed again, on an invoice with a new number.")
            }
        }
    }
}

private struct PaymentForm: View {
    let model: AppModel
    let invoice: Invoice
    @State private var amount: String
    @State private var method = PaymentMethod.zelle
    @State private var date = Date()
    @State private var reference = ""
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, invoice: Invoice, left: Int) {
        self.model = model
        self.invoice = invoice
        _amount = State(initialValue: Cents.plain(left))
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Amount in dollars", text: $amount).keyboardType(.decimalPad)
                Picker("How", selection: $method) {
                    ForEach([PaymentMethod.zelle, .cash, .check, .ach, .other], id: \.self) { Text($0.title).tag($0) }
                }
                DatePicker("Received", selection: $date, in: ...Date(), displayedComponents: .date)
                TextField(method == .check ? "Check number" : "Confirmation or note", text: $reference)
                if let problem { ProblemText(problem) }
            }
            .myInfo(model)
            .navigationTitle("Record a Payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
    }

    private func save() {
        guard let cents = Cents.parse(amount) else {
            problem = "Write the amount like 250 or 250.50."
            return
        }
        let payment = Payment(
            id: model.newId(), invoiceId: invoice.id, date: CaseDay.string(from: date, calendar: .current),
            amountCents: cents, method: method, reference: reference.trimmed.nilIfEmpty)
        if model.save({ try $0.add(payment) }) {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}
