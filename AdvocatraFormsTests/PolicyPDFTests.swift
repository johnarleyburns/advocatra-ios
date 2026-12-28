// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import PDFKit
import Testing

@testable import AdvocatraForms

@Suite struct PolicyPDFTests {
    @Test(arguments: PolicyKind.allCases) func everyPolicyFitsOnPaper(kind: PolicyKind) throws {
        var records = PracticeRecords.empty
        records.practice.name = "Zed Example, EA"
        records.practice.firmName = "Example Tax"
        records.practice.address = "1 Example Street\nHouston, TX 77001"
        records.practice.phone = "555-0100"
        var book = PolicyBook()
        for question in kind.questions(book) {
            book.answers[question] = PolicyKind.suggestion(for: question, practice: records.practice) ?? "An answer of the owner."
        }
        book.done = Set(kind.safeguards(book).dropLast(2))
        records.policies = book
        #expect(kind.problems(records).isEmpty)
        let data = try #require(
            LetterRenderer.pdf(text: "# \(kind.title)\n\n" + kind.text(records, day: "2027-03-01"), signers: [], title: kind.title))
        let pdf = try #require(PDFDocument(data: data))
        #expect(pdf.string?.contains("Example Tax") == true && pdf.string?.contains("03/01/2027") == true)
        if let folder = ProcessInfo.processInfo.environment["ADVOCATRA_SAMPLES"] {
            try data.write(to: URL(fileURLWithPath: folder).appendingPathComponent("Policy \(kind.rawValue).pdf"))
        }
    }
}
