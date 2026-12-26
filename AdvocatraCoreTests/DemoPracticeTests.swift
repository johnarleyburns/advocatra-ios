// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

/// The screenshots are public, so what they show must be sound and must not
/// belong to anybody.
@Suite struct DemoPracticeTests {
    @Test func everyLineOfTheMapHasSomebody() throws {
        let board = try DemoPractice.records().roadmapBoard()
        #expect(board.lines.allSatisfy { $0.count > 0 })
        #expect(board.withoutMatter.isEmpty)
    }

    @Test func noNumberCanBelongToAnyone() throws {
        let records = try DemoPractice.records()
        // No SSN begins with 000 and no EIN with 00.
        #expect(records.taxpayers.allSatisfy { ($0.taxpayerIdNumber ?? "00").hasPrefix("00") })
        #expect(
            records.taxpayers.filter { $0.type == .individual }
                .allSatisfy { ($0.taxpayerIdNumber ?? "000").hasPrefix("000") })
        // 555-0100 to 555-0199 are kept for fiction, and example.com for examples.
        for phone in records.taxpayers.flatMap(\.phones) + [records.practice.phone, records.practice.fax] {
            #expect(phone.contains("555-01"), "\(phone)")
        }
        for email in records.taxpayers.flatMap(\.emails) + [records.practice.email] {
            #expect(email.hasSuffix("@example.com"), "\(email)")
        }
    }

    @Test func itShowsEveryWayOfWorking() throws {
        let records = try DemoPractice.records()
        let kinds = Set(records.billing.engagements.map(\.pricingType))
        #expect(kinds == [.flat, .hourly, .proBono])
        let states = Set(records.billing.invoices.map { records.state(of: $0, today: DemoPractice.today) })
        #expect(states.isSuperset(of: [.paid, .partlyPaid, .open]))
        #expect(records.unbilledCents(engagementId: DemoPractice.featuredAgreementId) > 0)
        #expect(records.proBonoHours(year: 2027) > 0)
    }

    @Test func theFeaturedClientCanSignTheirForm() throws {
        let form = try DemoPractice.authorization(signed: true)
        #expect(form.problems(today: DemoPractice.today).isEmpty)
        #expect(try DemoPractice.letter().problems.isEmpty)
        #expect(!(try DemoPractice.letter().text.contains("{{")))
    }

    @Test func theFeaturedPiecesExist() throws {
        let records = try DemoPractice.records()
        #expect(records.taxpayer(DemoPractice.featuredClientId) != nil)
        #expect(records.matter(DemoPractice.featuredMatterId)?.taxpayerId == DemoPractice.featuredClientId)
        #expect(records.invoice(DemoPractice.featuredInvoiceId)?.taxpayerId == DemoPractice.featuredClientId)
        #expect(records.tasks.allSatisfy { records.matter($0.matterId) != nil })
        #expect(records.openTasks().allSatisfy { !isTaskOverdue($0, today: DemoPractice.today) })
    }
}
