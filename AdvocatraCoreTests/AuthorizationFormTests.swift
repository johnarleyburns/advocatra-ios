// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct AuthorizationFormTests {
    private let practice = PracticeProfile(
        name: "Pat Preparer", firmName: "Example Tax", address: "1 Main St\nAustin, TX 78701", phone: "512-555-0100",
        fax: "512-555-0101", email: "pat@example.com", cafNumber: "", ptin: "P00000000",
        designation: .enrolledAgent, jurisdiction: "", licenseNumber: "00-00000")
    private let mark = SignedMark(
        signature: Signature(strokes: [[.init(x: 0, y: 0), .init(x: 1, y: 0.2)]]), day: "2027-01-05")

    private func client(_ type: TaxpayerType = .individual) throws -> Taxpayer {
        try Taxpayer(
            id: "t", type: type, name: type == .individual ? "Ada Example" : "Example LLC",
            taxpayerIdNumber: "000123456", address: "2 Oak Ave\nDallas, TX 75201", phones: ["214-555-0100"])
    }

    private func form(_ kind: AuthorizationKind, client: Taxpayer? = nil) throws -> AuthorizationForm {
        AuthorizationForm(
            kind: kind, client: try client ?? self.client(), practice: practice,
            lines: [.init(description: "Income", taxForm: "1040", years: [2021, 2022, 2023])])
    }

    private func text(_ entries: [FormEntry], page: Int, x: Double, y: Double) -> String? {
        entries.first { $0.page == page && $0.box.x == x && $0.box.y == y }.flatMap {
            if case let .text(lines) = $0.content { lines.joined(separator: "|") } else { nil }
        }
    }

    @Test func form2848SaysWhoAndWhat() throws {
        let entries = try form(.form2848).entries()
        #expect(text(entries, page: 0, x: 36, y: 636) == "Ada Example")
        #expect(text(entries, page: 0, x: 36, y: 612) == "2 Oak Ave|Dallas, TX 75201")
        #expect(text(entries, page: 0, x: 338, y: 636) == "000-12-3456")
        #expect(text(entries, page: 0, x: 36, y: 564) == "Pat Preparer")
        #expect(text(entries, page: 0, x: 36, y: 228) == "Income")
        #expect(text(entries, page: 0, x: 302, y: 228) == "1040")
        #expect(text(entries, page: 0, x: 446, y: 228) == "2021 thru 2023")
        #expect(text(entries, page: 1, x: 36, y: 144) == "c")
        #expect(text(entries, page: 1, x: 180, y: 144) == "00-00000")
    }

    /// Instructions for Form 2848 and Form 8821: without a CAF number, enter "None".
    @Test func aMissingCAFNumberIsNone() throws {
        #expect(text(try form(.form2848).entries(), page: 0, x: 389, y: 576) == "None")
        #expect(text(try form(.form8821).entries(), page: 0, x: 359, y: 600) == "None")
    }

    @Test func eachKindOfNumberHasItsOwnBox() throws {
        var person = try client()
        person.taxpayerIdNumber = "900701234"
        person.employerIdNumber = "001234567"
        let entries = try form(.form2848, client: person).entries()
        #expect(text(entries, page: 0, x: 338, y: 636) == nil)
        #expect(text(entries, page: 0, x: 421, y: 636) == "900-70-1234")
        #expect(text(entries, page: 0, x: 500, y: 636) == "00-1234567")
        let company = try form(.form2848, client: client(.business)).entries()
        #expect(text(company, page: 0, x: 500, y: 636) == "00-0123456")
    }

    @Test func onlySomeoneSigningForABusinessGivesATitle() throws {
        var business = try form(.form2848, client: client(.business))
        #expect(business.problems(today: "2027-01-05").contains(.signer))
        business.signerName = "Ada Example"
        business.signerTitle = "Member"
        #expect(business.problems(today: "2027-01-05").isEmpty)
        let entries = business.entries()
        #expect(text(entries, page: 1, x: 360, y: 552) == "Member")
        #expect(text(entries, page: 1, x: 36, y: 516) == "Ada Example")
        #expect(text(entries, page: 1, x: 274, y: 516) == "Example LLC")

        let person = try form(.form2848).entries()
        #expect(text(person, page: 1, x: 36, y: 516) == "Ada Example")
        #expect(text(person, page: 1, x: 274, y: 516) == nil)
    }

    @Test func aDateAppearsOnlyWithItsSignature() throws {
        var signed = try form(.form2848)
        #expect(!signed.entries().contains { if case .signature = $0.content { true } else { false } })
        #expect(text(signed.entries(), page: 1, x: 274, y: 552) == nil)
        signed.clientMark = mark
        #expect(text(signed.entries(), page: 1, x: 274, y: 552) == "01/05/2027")
        #expect(text(signed.entries(), page: 1, x: 518, y: 144) == nil)
        signed.practitionerMark = mark
        #expect(text(signed.entries(), page: 1, x: 518, y: 144) == "01/05/2027")
    }

    @Test func form8821NamesTheDesigneeWhoDoesNotSign() throws {
        var form = try form(.form8821)
        form.clientMark = mark
        form.practitionerMark = mark
        let entries = form.entries()
        #expect(text(entries, page: 0, x: 36, y: 636) == "Ada Example|2 Oak Ave|Dallas, TX 75201")
        #expect(text(entries, page: 0, x: 36, y: 564) == "Pat Preparer|1 Main St|Austin, TX 78701")
        #expect(text(entries, page: 0, x: 36, y: 384) == "Income")
        // Instructions for Form 8821, line 3, column (d).
        #expect(text(entries, page: 0, x: 447, y: 384) == "not applicable")
        #expect(entries.count { if case .signature = $0.content { true } else { false } } == 1)
        #expect(entries.allSatisfy { $0.page == 0 })
    }

    @Test func boxesAreTickedOnlyWhenAsked() throws {
        func ticks(_ form: AuthorizationForm) -> Int {
            form.entries().count { if case .check = $0.content { true } else { false } }
        }
        for kind in AuthorizationKind.allCases {
            var form = try form(kind)
            form.sendsCopies = false
            #expect(ticks(form) == 0)
            form.sendsCopies = true
            #expect(ticks(form) == 1)
            form.allowsIntermediateServiceProvider = true
            form.keepsPriorAuthorizations = true
            #expect(ticks(form) == 3)
        }
    }

    @Test func whatTheIRSWouldReturnIsNamedFirst() throws {
        #expect(try form(.form2848).problems(today: "2027-01-05").isEmpty)

        var empty = try form(.form2848)
        empty.lines = []
        #expect(empty.problems(today: "2027-01-05") == [.matters])
        empty.lines = [.init(description: "Income", taxForm: "1040", years: [])]
        #expect(empty.problems(today: "2027-01-05") == [.matters])
        empty.lines = Array(repeating: .init(description: "Income", taxForm: "1040", years: [2023]), count: 4)
        #expect(empty.problems(today: "2027-01-05") == [.tooManyMatters])

        var nobody = try form(.form2848)
        nobody.client.taxpayerIdNumber = nil
        nobody.client.address = nil
        #expect(nobody.problems(today: "2027-01-05") == [.clientNumber, .clientAddress])

        var practice = try form(.form2848)
        practice.practice.licenseNumber = ""
        #expect(practice.problems(today: "2027-01-05") == [.credential])
        practice.practice.designation = .attorney
        #expect(practice.problems(today: "2027-01-05") == [.credential])
        practice.practice.jurisdiction = "TX"
        #expect(practice.problems(today: "2027-01-05").isEmpty)
        practice.practice.address = ""
        #expect(practice.problems(today: "2027-01-05") == [.practice])
    }

    /// Received in 2027, periods after 2030 are not recorded.
    @Test func yearsTooFarAheadAreNamed() throws {
        var form = try form(.form8821)
        form.lines[0].years = [2030]
        #expect(form.problems(today: "2027-01-05").isEmpty)
        form.lines[0].years = [2031]
        #expect(form.problems(today: "2027-01-05") == [.yearsTooFarAhead])
    }

    @Test func aLongAddressStillFitsItsLines() throws {
        var form = try form(.form2848)
        form.client.address = "c/o Someone\n2 Oak Ave\nSuite 5\n\nDallas, TX 75201"
        #expect(text(form.entries(), page: 0, x: 36, y: 612) == "c/o Someone, 2 Oak Ave, Suite 5|Dallas, TX 75201")
    }

    @Test func theFirstLineComesFromTheMatter() throws {
        let matter = try Matter(
            id: "m", taxpayerId: "t", category: .examination, matterType: "Audit", status: .open,
            taxYears: [2023], openedDate: "2027-01-05")
        #expect(ActLine.suggested(for: matter) == ActLine(description: "Income", taxForm: "1040", years: [2023]))
        let trust = try Matter(
            id: "m", taxpayerId: "t", category: .employmentTax, matterType: "TFRP", status: .open,
            openedDate: "2027-01-05")
        #expect(ActLine.suggested(for: trust) == ActLine(description: "Employment", taxForm: "941", years: []))
        // Penalties that belong to no return: "Civil Penalty", with "Not Applicable" for the form.
        #expect(ActLine.civilPenalty(years: [2022]).taxForm == "Not Applicable")
    }
}

@Suite struct SignatureTests {
    private let box = FormBox(x: 100, y: 200, width: 200, height: 20)

    @Test func aSignatureKeepsItsShapeAndStaysInItsBox() {
        // Drawn small in a corner of the pad, y growing downward as on a screen.
        let signature = Signature(strokes: [[.init(x: 0.1, y: 0.1), .init(x: 0.3, y: 0.15)]])
        let points = signature.strokes(fitting: box).flatMap(\.self)
        #expect(points.allSatisfy { (100...300).contains($0.x) && (200...220).contains($0.y) })
        let width = points[1].x - points[0].x
        let height = points[0].y - points[1].y
        #expect(abs(width / height - 4) < 0.001)
        #expect(height > 0, "down on the screen is down on the page")
    }

    @Test func aFewDotsAreNotASignature() {
        #expect(Signature(strokes: []).isBlank)
        #expect(Signature(strokes: [[.init(x: 0.5, y: 0.1)]]).isBlank)
        #expect(!Signature(strokes: [[.init(x: 0.1, y: 0.1), .init(x: 0.5, y: 0.2)]]).isBlank)
    }

    @Test func aStraightLineDoesNotDivideByZero() {
        let flat = Signature(strokes: [[.init(x: 0.1, y: 0.1), .init(x: 0.9, y: 0.1)]])
        #expect(flat.strokes(fitting: box).flatMap(\.self).allSatisfy { $0.x.isFinite && $0.y.isFinite })
    }
}
