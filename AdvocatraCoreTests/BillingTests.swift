// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct CentsTests {
    @Test func readsWhatPeopleType() {
        #expect(Cents.parse("1,250.50") == 125_050)
        #expect(Cents.parse("$80") == 8_000)
        #expect(Cents.parse(" 0.5 ") == 50)
        #expect(Cents.parse(".75") == 75)
    }

    @Test(arguments: ["", "abc", "1.234", "-5", "1.2.3", "$", ".", "99999999999999999999", "1,2,3x"])
    func refusesWhatIsNotAnAmount(_ text: String) { #expect(Cents.parse(text) == nil) }

    @Test func writesDollars() {
        #expect(Cents.text(125_050) == "$1,250.50")
        #expect(Cents.text(5) == "$0.05")
        #expect(Cents.text(100_000_000) == "$1,000,000.00")
        #expect(Cents.plain(125_050) == "1250.50")
    }
}

@Suite struct ServiceCatalogTests {
    private let service = Service(id: "s", name: "Form 1040, W-2 only", pricing: .flat, amountCents: 8_000)

    /// 31 CFR 10.30(b)(2): no more than the published rate for at least 30
    /// calendar days after the last date on which it was published.
    @Test func aPublishedFeeCannotRiseForThirtyDays() throws {
        var records = PracticeRecords.empty
        try records.save(service, today: "2027-01-01")
        records.billing.feesLastPublished = "2027-01-01"
        var raised = service
        raised.amountCents = 9_000
        for day in ["2027-01-01", "2027-01-30", "2027-01-31"] {
            #expect(throws: CaseValidationError.self) { try records.save(raised, today: day) }
        }
        #expect(records.billing.services == [service])
        try records.save(raised, today: "2027-02-01")
        #expect(records.billing.services == [raised])
    }

    @Test func aFeeMayFallOrANewServiceAppearAnyTime() throws {
        var records = PracticeRecords.empty
        try records.save(service, today: "2027-01-01")
        records.billing.feesLastPublished = "2027-01-01"
        var cheaper = service
        cheaper.amountCents = 7_000
        try records.save(cheaper, today: "2027-01-02")
        try records.save(Service(id: "n", name: "Penalty letter", pricing: .hourly, amountCents: 30_000), today: "2027-01-02")
        #expect(records.billing.services.count == 2)
    }

    @Test func withoutPublishingNothingIsHeld() throws {
        var records = PracticeRecords.empty
        try records.save(service, today: "2027-01-01")
        var raised = service
        raised.amountCents = 9_000
        try records.save(raised, today: "2027-01-02")
        #expect(records.billing.services == [raised])
    }

    /// Hourly and flat are different promises, so changing one into the other waits too.
    @Test func changingHowAPublishedServiceIsPricedWaitsToo() throws {
        var records = PracticeRecords.empty
        try records.save(service, today: "2027-01-01")
        records.billing.feesLastPublished = "2027-01-01"
        var hourly = service
        hourly.pricing = .hourly
        #expect(throws: CaseValidationError.self) { try records.save(hourly, today: "2027-01-02") }
    }
}

@Suite struct InvoicingTests {
    private func records(_ pricing: EngagementPricingType) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        records.save(
            try Engagement(
                id: "e", taxpayerId: "t", description: "2026 returns", services: ["Form 1040", "Schedule C"],
                pricingType: pricing, committedAmountCents: pricing == .flat ? 50_000 : nil,
                hourlyRateCentsPerHour: pricing == .hourly ? 30_000 : nil, status: .active, createdAt: "2027-01-05"))
        return records
    }

    private func time(_ id: String, _ hours: Double, billable: Bool = true) throws -> TimeEntry {
        try TimeEntry(
            id: id, engagementId: "e", date: "2027-01-0\(id)", durationHours: hours, description: "Work \(id)",
            billable: billable, rateAtEntryCentsPerHour: 30_000)
    }

    @Test func aFixedFeeIsBilledOnce() throws {
        var records = try records(.flat)
        #expect(records.unbilledCents(engagementId: "e") == 50_000)
        let invoice = try #require(try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09"))
        #expect(invoice.invoiceNumber == 1001)
        #expect(invoiceSubtotalCents(invoice) == 50_000)
        #expect(invoice.lineItems.map(\.description) == ["2026 returns: Form 1040, Schedule C"])
        #expect(records.unbilledCents(engagementId: "e") == 0)
        #expect(try records.issueInvoice(engagementId: "e", id: "j", on: "2027-01-11", due: "2027-02-09") == nil)
    }

    @Test func hoursAreBilledOnceAndOnlyBillableOnes() throws {
        var records = try records(.hourly)
        for entry in [try time("1", 0.25), try time("2", 1.5), try time("3", 2, billable: false)] { records.save(entry) }
        #expect(records.unbilledCents(engagementId: "e") == 52_500)
        let invoice = try #require(try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09"))
        #expect(invoice.lineItems.map(\.amountCents) == [7_500, 45_000])
        #expect(records.unbilledCents(engagementId: "e") == 0)

        records.save(try time("4", 1))
        #expect(records.unbilledCents(engagementId: "e") == 30_000)
        let next = try #require(try records.issueInvoice(engagementId: "e", id: "j", on: "2027-01-20", due: "2027-02-19"))
        #expect(next.invoiceNumber == 1002)
        #expect(invoiceSubtotalCents(next) == 30_000)
    }

    @Test func billedTimeCannotChange() throws {
        var records = try records(.hourly)
        records.save(try time("1", 1))
        _ = try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09")
        records.deleteTime("1")
        records.save(try time("1", 9))
        #expect(records.billing.timeEntries.map(\.durationHours) == [1])
    }

    @Test func proBonoWorkIsTrackedAndNeverBilled() throws {
        var records = try records(.proBono)
        records.save(try time("1", 2.5))
        records.save(try time("2", 1))
        #expect(records.unbilledCents(engagementId: "e") == 0)
        #expect(try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09") == nil)
        #expect(records.proBonoHours(year: 2027) == 3.5)
        #expect(records.proBonoHours(year: 2026) == 0)
    }

    @Test func aVoidInvoiceGivesItsWorkBackAndKeepsItsNumber() throws {
        for pricing in [EngagementPricingType.flat, .hourly] {
            var records = try records(pricing)
            records.save(try time("1", 1))
            let owed = records.unbilledCents(engagementId: "e")
            _ = try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09")
            try records.void(invoiceId: "i")
            #expect(records.unbilledCents(engagementId: "e") == owed)
            #expect(records.outstandingCents(taxpayerId: "t") == 0)
            let next = try #require(try records.issueInvoice(engagementId: "e", id: "j", on: "2027-01-10", due: "2027-02-09"))
            #expect(next.invoiceNumber == 1002)
        }
    }

    @Test func paymentsBringTheBalanceDownAndCannotPassIt() throws {
        var records = try records(.flat)
        let invoice = try #require(try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09"))
        func state(_ today: String) -> InvoiceState { records.state(of: invoice, today: today) }
        #expect(state("2027-02-09") == .open)
        #expect(state("2027-02-10") == .overdue)
        try records.add(Payment(id: "p", invoiceId: "i", date: "2027-01-15", amountCents: 20_000, method: .zelle))
        #expect(state("2027-01-16") == .partlyPaid)
        #expect(state("2027-02-10") == .overdue)
        #expect(records.outstandingCents(taxpayerId: "t") == 30_000)
        #expect(throws: CaseValidationError.self) {
            try records.add(Payment(id: "q", invoiceId: "i", date: "2027-01-15", amountCents: 30_001, method: .cash))
        }
        #expect(throws: CaseValidationError.self) {
            try records.add(Payment(id: "q", invoiceId: "i", date: "2027-01-15", amountCents: 0, method: .cash))
        }
        try records.add(Payment(id: "q", invoiceId: "i", date: "2027-01-15", amountCents: 30_000, method: .cash))
        #expect(state("2027-02-10") == .paid)
        #expect(throws: CaseValidationError.self) { try records.void(invoiceId: "i") }
    }

    @Test func anArrangementWithInvoicesCannotBeDeleted() throws {
        var records = try records(.flat)
        _ = try records.issueInvoice(engagementId: "e", id: "i", on: "2027-01-10", due: "2027-02-09")
        #expect(throws: CaseValidationError.self) { try records.deleteEngagement("e") }
        var fresh = try self.records(.hourly)
        fresh.save(try time("1", 1))
        try fresh.deleteEngagement("e")
        #expect(fresh.billing.engagements.isEmpty && fresh.billing.timeEntries.isEmpty)
    }

    @Test func theLetterSaysTheFee() throws {
        #expect(try records(.flat).billing.engagements[0].feeText == "A fixed fee of $500.00 for: Form 1040, Schedule C.")
        #expect(try records(.hourly).billing.engagements[0].feeText == "$300.00 per hour, for: Form 1040, Schedule C.")
        #expect(try records(.proBono).billing.engagements[0].feeText == "I do this work pro bono. You owe no fee.")
    }
}

@Suite struct CashWatchTests {
    private func records(_ payments: [(String, Int, PaymentMethod)]) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.billing.invoices = [
            try Invoice(
                id: "i", taxpayerId: "t", engagementIds: ["e"], invoiceNumber: 1001, issueDate: "2026-01-01",
                dueDate: "2026-01-31",
                lineItems: [.init(description: "x", quantity: 1, rateCents: 5_000_000, amountCents: 5_000_000)],
                status: .sent)
        ]
        for (index, payment) in payments.enumerated() {
            try records.add(
                Payment(id: "\(index)", invoiceId: "i", date: payment.0, amountCents: payment.1, method: payment.2))
        }
        return records
    }

    /// Form 8300: more than $10,000 in cash, in one or related payments within 12 months.
    @Test func cashFromOneClientIsAddedUpOverTwelveMonths() throws {
        let exactly = try records([("2027-01-05", 600_000, .cash), ("2027-03-05", 400_000, .cash)])
        #expect(!exactly.mayNeedForm8300(taxpayerId: "t", today: "2027-03-05"))
        let over = try records([("2027-01-05", 600_000, .cash), ("2027-03-05", 400_001, .cash)])
        #expect(over.mayNeedForm8300(taxpayerId: "t", today: "2027-03-05"))
        #expect(!over.mayNeedForm8300(taxpayerId: "other", today: "2027-03-05"))
        let old = try records([("2026-01-05", 600_000, .cash), ("2027-03-05", 400_001, .cash)])
        #expect(!old.mayNeedForm8300(taxpayerId: "t", today: "2027-03-05"))
        let zelle = try records([("2027-01-05", 600_000, .zelle), ("2027-03-05", 900_000, .cash)])
        #expect(!zelle.mayNeedForm8300(taxpayerId: "t", today: "2027-03-05"))
    }
}

@Suite struct LedgerExportTests {
    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .business, name: "Smith, \"Jo\" LLC"))
        records.billing.invoices = [
            try Invoice(
                id: "i", taxpayerId: "t", engagementIds: ["e"], invoiceNumber: 1001, issueDate: "2027-01-01",
                dueDate: "2027-01-31",
                lineItems: [.init(description: "Audit of 2023", quantity: 1, rateCents: 100_000, amountCents: 100_000)],
                status: .sent)
        ]
        try records.add(Payment(id: "abc", invoiceId: "i", date: "2027-01-20", amountCents: 25_050, method: .cash))
        try records.add(Payment(id: "def", invoiceId: "i", date: "2027-01-10", amountCents: 10_000, method: .zelle))
        return records
    }

    @Test func onlyMoneyTheBankWillNotShowIsExported() throws {
        #expect(
            try records().paymentsCsv(from: "2027-01-01", to: "2027-12-31", methods: [.cash])
                == """
                Date,Description,Amount,Category,Reference
                2027-01-20,"Smith, ""Jo"" LLC, invoice 1001",250.50,Income:Tax Practice,ADV-abc

                """)
    }

    @Test func allPaymentsComeInDateOrder() throws {
        let rows = try records().paymentsCsv(from: "2027-01-01", to: "2027-12-31", methods: Set(PaymentMethod.allCases))
            .split(separator: "\n")
        #expect(rows.count == 3)
        #expect(rows[1].hasPrefix("2027-01-10"))
    }

    /// What the work was about is the client's secret, and the ledger does not need it.
    @Test func theLedgerNeverLearnsWhatTheWorkWas() throws {
        let csv = try records().paymentsCsv(from: "2027-01-01", to: "2027-12-31", methods: Set(PaymentMethod.allCases))
        #expect(!csv.contains("Audit"))
        #expect(try records().paymentsCsv(from: "2028-01-01", to: "2028-12-31", methods: [.cash]).split(separator: "\n").count == 1)
    }

    /// A spreadsheet runs a cell that begins like a formula.
    @Test func aNameCannotBecomeAFormula() throws {
        var records = try records()
        records.save(try Taxpayer(id: "t", type: .business, name: "=HYPERLINK(1)"))
        let csv = records.paymentsCsv(from: "2027-01-01", to: "2027-12-31", methods: [.cash])
        #expect(csv.contains(",\"'=HYPERLINK(1), invoice 1001\","))
    }
}

@Suite struct BillingFormatTests {
    @Test func recordsFromBeforeBillingStillOpen() throws {
        let json = #"{"billing":{"feeSchedules":[],"engagements":[],"timeEntries":[],"invoices":[],"payments":[]},"#
            + #""practice":{"name":"Pat","firmName":"","address":"","phone":"","fax":"","email":"","cafNumber":"","#
            + #""ptin":"","designation":"c","jurisdiction":"","licenseNumber":""}}"#
        let records = try JSONDecoder().decode(PracticeRecords.self, from: Data(json.utf8))
        #expect(records.practice.name == "Pat")
        #expect(records.practice.zelle == nil)
        #expect(records.billing == .empty)
    }
}
