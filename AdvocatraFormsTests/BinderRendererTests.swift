// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import PDFKit
import Testing

@testable import AdvocatraForms

@Suite struct BinderRendererTests {
    private func records(papers: Int) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.firmName = "Example Tax"
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        records.save(
            try Matter(
                id: "m", taxpayerId: "t", category: .examination, matterType: "Office audit", status: .open, taxYears: [2023],
                openedDate: "2027-01-05"))
        for day in 10...28 {
            records.save(
                try Correspondence(
                    id: "c\(day)", matterId: "m", direction: .outbound, method: .phone, date: "2027-01-\(day)",
                    summary: "Call number \(day) about the records that the examiner asked for in the first letter.", time: "09:15", role: .irs))
        }
        for number in 0..<papers {
            records.save(
                CaseDocument(
                    id: "d\(number)", taxpayerId: "t", matterId: "m", type: .notice, description: "Exhibit \(number)",
                    fileRef: "r\(number)", uploadedAt: "2027-01-05T00:00:\(number < 10 ? "0" : "")\(number)Z"))
        }
        return records
    }

    private func keep(_ data: Data, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["ADVOCATRA_SAMPLES"] else { return }
        try data.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".pdf"))
    }

    private func paper(_ text: String) -> Data? { LetterRenderer.pdf(text: text, signers: [], title: "Paper") }

    private func binder(papers: Int, _ paper: @escaping @Sendable (CaseDocument) -> Data?) throws -> (BinderRenderer.Result, PDFDocument) {
        let records = try records(papers: papers)
        let result = try #require(
            BinderRenderer.make(
                clientId: "t", options: .init(audience: .outside, matterId: nil), records: records, day: "2027-03-01",
                calendar: .current, paper: paper))
        return (result, try #require(PDFDocument(data: result.pdf)))
    }

    /// Enough papers for a table of contents of two pages, so that its own length has to be counted in.
    @Test(arguments: [0, 1, 3, 70]) func theContentsPointToTheRightPages(papers: Int) throws {
        let (result, pdf) = try binder(papers: papers) { LetterRenderer.pdf(text: "Inside \($0.description).", signers: [], title: "x") }
        #expect(result.missing.isEmpty && result.pages == pdf.pageCount)
        if papers == 3 { try keep(result.pdf, "Client binder") }
        let all = pdf.string ?? ""
        #expect((10...28).allSatisfy { all.contains("Call number \($0)") })
        for number in 0..<papers {
            let row = try #require(all.split(separator: "\n").first { $0.hasPrefix("Page ") && $0.hasSuffix(": \(number + 1). Exhibit \(number)") })
            let page = try #require(Int(row.dropFirst(5).prefix { $0.isNumber }))
            #expect(pdf.page(at: page - 1)?.string?.contains("Document \(number + 1)") == true)
            #expect(pdf.page(at: page)?.string?.contains("Inside Exhibit \(number).") == true)
        }
        #expect(pdf.outlineRoot?.numberOfChildren == papers + 1)
    }

    @Test func aPaperThatCannotBeOpenedIsNamedAndSaidToBeMissing() throws {
        let (result, pdf) = try binder(papers: 2) { $0.id == "d0" ? nil : LetterRenderer.pdf(text: "Here", signers: [], title: "x") }
        #expect(result.missing == ["Exhibit 0"])
        #expect(pdf.string?.contains("This file could not be opened and is not in this binder.") == true)
    }

    @Test func aPaperIsNotWrittenOn() throws {
        let data = try #require(paper("Just this."))
        let original = try #require(PDFDocument(data: data))
        let (_, pdf) = try binder(papers: 1) { _ in LetterRenderer.pdf(text: "Just this.", signers: [], title: "x") }
        #expect(pdf.page(at: pdf.pageCount - 1)?.string == original.page(at: 0)?.string)
    }
}
