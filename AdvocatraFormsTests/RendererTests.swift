// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import PDFKit
import Testing

@testable import AdvocatraForms

@Suite struct RendererTests {
    private let mark = SignedMark(
        signature: Signature(strokes: [
            (0...60).map { step in
                let t = Double(step) / 60
                return SignaturePoint(x: 0.1 + 0.7 * t, y: 0.12 + 0.07 * sin(t * 25) * (1 - t / 2))
            }
        ]), day: "2027-01-05")

    private let practice = PracticeProfile(
        name: "Pat Preparer", firmName: "Example Tax", address: "1 Main Street, Suite 200\nAustin, TX 78701",
        phone: "512-555-0100", fax: "512-555-0101", email: "pat@example.com", cafNumber: "0000-00000R",
        ptin: "P00000000", designation: .certifiedPublicAccountant, jurisdiction: "TX", licenseNumber: "000000")

    private func form(_ kind: AuthorizationKind) throws -> AuthorizationForm {
        var form = AuthorizationForm(
            kind: kind,
            client: try Taxpayer(
                id: "t", type: .business, name: "Example Holdings LLC", taxpayerIdNumber: "001234567",
                address: "2 Oak Avenue\nDallas, TX 75201", phones: ["214-555-0100"]),
            practice: practice,
            lines: [
                .init(description: "Income", taxForm: "1120-S", years: [2021, 2022, 2023]),
                .init(description: "Employment", taxForm: "941", years: [2022, 2024]),
                .civilPenalty(years: [2022]),
            ])
        form.signerName = "Ada Example"
        form.signerTitle = "Managing Member"
        form.allowsIntermediateServiceProvider = true
        form.keepsPriorAuthorizations = true
        form.clientMark = mark
        form.practitionerMark = mark
        return form
    }

    /// CI prints these, so that a person can look at them.
    private func keep(_ data: Data, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["ADVOCATRA_SAMPLES"] else { return }
        try data.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".pdf"))
    }

    @Test(arguments: AuthorizationKind.allCases)
    func theFilledFormHasEveryPageAndEveryEntryInItsBox(_ kind: AuthorizationKind) throws {
        let form = try form(kind)
        let data = try #require(FormRenderer.pdf(form))
        try keep(data, kind.rawValue)
        let document = try #require(PDFDocument(data: data))
        #expect(document.pageCount == (kind == .form2848 ? 2 : 1))
        for entry in form.entries() {
            guard case let .text(rows) = entry.content else { continue }
            let page = try #require(document.page(at: entry.page))
            let box = CGRect(x: entry.box.x, y: entry.box.y, width: entry.box.width, height: entry.box.height)
            let read = page.selection(for: box)?.string ?? ""
            let flat = read.filter { !$0.isWhitespace }
            for row in rows { #expect(flat.contains(row.filter { !$0.isWhitespace }), "\(row) is not in \(read)") }
        }
    }

    @Test(arguments: AuthorizationKind.allCases)
    func theFilledFormHasNoFieldsLeft(_ kind: AuthorizationKind) throws {
        let document = try #require(PDFDocument(data: try #require(FormRenderer.pdf(form(kind)))))
        #expect((0..<document.pageCount).allSatisfy { document.page(at: $0)?.annotations.isEmpty == true })
    }

    /// If the IRS form is replaced, the entries must be placed again.
    @Test func theBlankFormsAreTheRevisionTheBoxesWereMeasuredOn() throws {
        for (kind, revision) in [(AuthorizationKind.form2848, "(Rev. January 2021)"), (.form8821, "(Rev. January 2021)")] {
            let blank = try #require(FormRenderer.blank(kind))
            #expect(PDFDocument(cgPDF: blank).page(at: 0)?.string?.contains(revision) == true)
        }
    }

    @Test func longTextShrinksToFitItsBox() {
        let box = FormBox(x: 0, y: 0, width: 100, height: 12)
        let rows = ["A very long company name that would never fit at nine points, Inc."]
        let size = PDFWriter.size(for: rows, in: box)
        #expect(size < 9)
        #expect(PDFWriter.width(PDFWriter.line(rows[0], size: size)) <= 97)
    }

    @Test(arguments: [1, 6])
    func theLetterKeepsAllItsWordsAndItsSignatures(_ copies: Int) throws {
        let letter = EngagementLetter(
            template: Array(repeating: EngagementLetter.starterTemplate, count: copies).joined(separator: "\n\n"),
            client: try form(.form2848).client, practice: practice,
            services: "Represent you before the IRS in the examination of your 2021 to 2023 income tax returns.",
            years: [2021, 2022, 2023], fee: "$300 per hour, billed monthly.", day: "2027-01-05")
        let data = try #require(
            LetterRenderer.pdf(
                text: letter.text,
                signers: [
                    .init(name: "Ada Example", caption: "Managing Member, Example Holdings LLC", mark: mark),
                    .init(name: "Pat Preparer", caption: "Example Tax", mark: nil),
                ]))
        try keep(data, "Letter \(copies)")
        let document = try #require(PDFDocument(data: data))
        #expect(document.pageCount >= copies)
        let text = (document.string ?? "").filter { !$0.isWhitespace }
        for part in ["Represent you before the IRS", "$300 per hour", "Date: 01/05/2027", "Managing Member, Example"] {
            #expect(text.contains(part.filter { !$0.isWhitespace }))
        }
        #expect(!text.contains("#"))
        #expect(document.page(at: document.pageCount - 1)?.string?.contains("Pat Preparer") == true)
    }
}
