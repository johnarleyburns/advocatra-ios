// SPDX-License-Identifier: AGPL-3.0-only

public enum InvoiceState: String, Sendable, Equatable {
    case open = "Open"
    case partlyPaid = "Partly paid"
    case overdue = "Overdue"
    case paid = "Paid"
    case void = "Void"
}

/// Agreements, hours, invoices and payments: what the screens ask, and the only
/// ways they change them. Work is billed once, and what was billed stays put.
extension PracticeRecords {
    // MARK: Reading

    public func engagement(_ id: String) -> Engagement? { billing.engagements.first { $0.id == id } }
    public func invoice(_ id: String) -> Invoice? { billing.invoices.first { $0.id == id } }

    public func engagements(taxpayerId: String) -> [Engagement] {
        billing.engagements.filter { $0.taxpayerId == taxpayerId }
            .sorted { ($0.createdAt, $0.id) > ($1.createdAt, $1.id) }
    }

    public func time(engagementId: String) -> [TimeEntry] {
        billing.timeEntries.filter { $0.engagementId == engagementId }.sorted { ($0.date, $0.id) > ($1.date, $1.id) }
    }

    /// Newest first.
    public func invoices(taxpayerId: String? = nil, engagementId: String? = nil) -> [Invoice] {
        billing.invoices.filter {
            (taxpayerId == nil || $0.taxpayerId == taxpayerId)
                && (engagementId.map($0.engagementIds.contains) ?? true)
        }.sorted { $0.invoiceNumber > $1.invoiceNumber }
    }

    public func payments(invoiceId: String) -> [Payment] {
        billing.payments.filter { $0.invoiceId == invoiceId }.sorted { ($0.date, $0.id) < ($1.date, $1.id) }
    }

    public func outstandingCents(_ invoice: Invoice) -> Int {
        invoice.status == .void ? 0 : invoiceAmountOutstandingCents(invoice, payments: billing.payments)
    }

    public func outstandingCents(taxpayerId: String? = nil) -> Int {
        invoices(taxpayerId: taxpayerId).reduce(0) { $0 + outstandingCents($1) }
    }

    public func state(of invoice: Invoice, today: String) -> InvoiceState {
        if invoice.status == .void { return .void }
        let left = outstandingCents(invoice)
        if left == 0 { return .paid }
        if invoice.dueDate < today { return .overdue }
        return left < invoiceSubtotalCents(invoice) ? .partlyPaid : .open
    }

    /// What could be put on an invoice now.
    public func unbilledCents(engagementId: String) -> Int {
        lines(engagementId: engagementId).reduce(0) { $0 + $1.amountCents }
    }

    public func proBonoHours(year: Int) -> Double {
        let free = Set(billing.engagements.filter { $0.pricingType == .proBono }.map(\.id))
        return billing.timeEntries.filter { free.contains($0.engagementId) && $0.date.hasPrefix("\(year)-") }
            .reduce(0) { $0 + $1.durationHours }
    }

    private func lines(engagementId: String) -> [InvoiceLineItem] {
        guard let engagement = engagement(engagementId) else { return [] }
        switch engagement.pricingType {
        case .flat:
            let billed = billing.invoices.contains { $0.status != .void && $0.engagementIds.contains(engagementId) }
            guard !billed, let amount = engagement.committedAmountCents, amount > 0 else { return [] }
            let included = engagement.services.joined(separator: ", ")
            return [
                InvoiceLineItem(
                    description: engagement.description + (included.isEmpty ? "" : ": " + included), quantity: 1,
                    rateCents: amount, amountCents: amount, engagementId: engagementId)
            ]
        case .hourly:
            return time(engagementId: engagementId).reversed()
                .filter { $0.invoiceId == nil && timeEntryAmountCents($0) > 0 }
                .map {
                    InvoiceLineItem(
                        description: "\(CaseDay.american($0.date))  \($0.description)", quantity: $0.durationHours,
                        rateCents: $0.rateAtEntryCentsPerHour, amountCents: timeEntryAmountCents($0),
                        sourceTimeEntryIds: [$0.id], engagementId: engagementId)
                }
        case .proBono, .retainer:
            return []
        }
    }

    // MARK: Changing

    public mutating func save(_ service: Service, today: String) throws {
        if let old = billing.services.first(where: { $0.id == service.id }),
            service.amountCents > old.amountCents || service.pricing != old.pricing,
            !PublishedFees.mayRise(lastPublished: billing.feesLastPublished, today: today)
        {
            throw CaseValidationError.invalidField(
                "Fee",
                "you published your fees on \(CaseDay.american(billing.feesLastPublished ?? "")). They may not rise "
                    + "for 30 days after that (31 CFR 10.30)")
        }
        billing.services.replaceOrAppend(service)
    }

    /// A study client has no fees, so that nothing invented reaches an invoice number or the books.
    public mutating func save(_ engagement: Engagement) {
        guard !isStudy(engagement.taxpayerId) else { return }
        billing.engagements.replaceOrAppend(engagement)
    }

    /// Hours that are on an invoice are not changed or deleted. Void the invoice first.
    public mutating func save(_ entry: TimeEntry) {
        guard !isBilled(entry.id) else { return }
        billing.timeEntries.replaceOrAppend(entry)
    }

    public mutating func deleteTime(_ id: String) {
        guard !isBilled(id) else { return }
        billing.timeEntries.removeAll { $0.id == id }
    }

    private func isBilled(_ timeId: String) -> Bool {
        billing.timeEntries.contains { $0.id == timeId && $0.invoiceId != nil }
    }

    public mutating func deleteEngagement(_ id: String) throws {
        guard !billing.invoices.contains(where: { $0.engagementIds.contains(id) }) else {
            throw CaseValidationError.invalidField("Agreement", "it has invoices, so it has to stay")
        }
        billing.engagements.removeAll { $0.id == id }
        billing.timeEntries.removeAll { $0.engagementId == id }
    }

    /// Bills everything that is not billed yet. Nil when there is nothing.
    public mutating func issueInvoice(
        engagementId: String, id: String, on day: String, due: String
    ) throws -> Invoice? {
        let lines = lines(engagementId: engagementId)
        guard !lines.isEmpty, let engagement = engagement(engagementId) else { return nil }
        let invoice = try Invoice(
            id: id, taxpayerId: engagement.taxpayerId, engagementIds: [engagementId],
            invoiceNumber: (billing.invoices.map(\.invoiceNumber).max() ?? 1000) + 1, issueDate: day, dueDate: due,
            lineItems: lines, status: .sent)
        let hours = Set(lines.flatMap(\.sourceTimeEntryIds))
        for index in billing.timeEntries.indices where hours.contains(billing.timeEntries[index].id) {
            billing.timeEntries[index].invoiceId = id
        }
        billing.invoices.append(invoice)
        return invoice
    }

    /// The number stays used, so a gap never needs explaining.
    public mutating func void(invoiceId: String) throws {
        guard let index = billing.invoices.firstIndex(where: { $0.id == invoiceId }) else { return }
        guard !billing.payments.contains(where: { $0.invoiceId == invoiceId }) else {
            throw CaseValidationError.invalidField("Invoice", "it has payments. Delete them first")
        }
        billing.invoices[index].status = .void
        for entry in billing.timeEntries.indices where billing.timeEntries[entry].invoiceId == invoiceId {
            billing.timeEntries[entry].invoiceId = nil
        }
    }

    public mutating func add(_ payment: Payment) throws {
        guard let invoice = invoice(payment.invoiceId), invoice.status != .void else {
            throw CaseValidationError.invalidField("Payment", "there is no open invoice for it")
        }
        guard payment.amountCents > 0, payment.amountCents <= outstandingCents(invoice) else {
            throw CaseValidationError.invalidField(
                "Payment", "it must be more than zero and at most \(Cents.text(outstandingCents(invoice)))")
        }
        billing.payments.append(payment)
    }

    public mutating func deletePayment(_ id: String) { billing.payments.removeAll { $0.id == id } }

    // MARK: Cash

    /// More than $10,000 in cash from one client in the 12 months up to `today`.
    /// Whether the payments are related is for a person to judge, so this only
    /// says "may". Source: IRS Form 8300 instructions and Publication 1544.
    public func mayNeedForm8300(taxpayerId: String, today: String) -> Bool {
        guard let year = Int(today.prefix(4)) else { return false }
        let yearAgo = "\(year - 1)" + today.dropFirst(4)
        let theirs = Set(billing.invoices.filter { $0.taxpayerId == taxpayerId }.map(\.id))
        let cash = billing.payments.filter {
            $0.method == .cash && theirs.contains($0.invoiceId) && $0.date > yearAgo && $0.date <= today
        }
        return cash.reduce(0) { $0 + $1.amountCents } > 1_000_000
    }

    // MARK: Accounting

    /// Payments received, as a CSV that Saldima and GnuCash import as
    /// transactions. It says who paid which invoice and never what the work was.
    public func paymentsCsv(from first: String, to last: String, methods: Set<PaymentMethod>) -> String {
        let rows =
            billing.payments
            .filter { methods.contains($0.method) && $0.date >= first && $0.date <= last }
            .sorted { ($0.date, $0.id) < ($1.date, $1.id) }
            .compactMap { payment -> String? in
                guard let invoice = invoice(payment.invoiceId) else { return nil }
                let name = taxpayer(invoice.taxpayerId)?.name ?? "Client"
                return [
                    payment.date, Self.csv("\(name), invoice \(invoice.invoiceNumber)"),
                    Cents.plain(payment.amountCents), "Income:Tax Practice", "ADV-\(payment.id)",
                ].joined(separator: ",")
            }
        return (["Date,Description,Amount,Category,Reference"] + rows).joined(separator: "\n") + "\n"
    }

    private static func csv(_ text: String) -> String {
        let safe = text.first.map { "=+-@\t\r".contains($0) } == true ? "'" + text : text
        return "\"" + safe.split(separator: "\"", omittingEmptySubsequences: false).joined(separator: "\"\"") + "\""
    }
}
