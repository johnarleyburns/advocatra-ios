// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import PDFKit

/// A client's documentation as one PDF: contents, the record, then every paper behind a page that names it.
/// The papers themselves are never written on.
public enum BinderRenderer {
    public struct Result: Sendable {
        public let pdf: Data
        public let pages: Int
        /// Papers that are named but not in it.
        public let missing: [String]
    }

    /// `paper` reads the file of a document. It can take a while, so call this away from the main thread.
    public static func make(
        clientId: String, options: BinderOptions, records: PracticeRecords, day: String, calendar: Calendar,
        paper: @Sendable (CaseDocument) -> Data?
    ) -> Result? {
        guard let record = Binder.record(clientId: clientId, options: options, in: records, calendar: calendar),
            let recordPages = pages(record, from: 1)?.pageCount
        else { return nil }

        var missing: [String] = []
        let documents = Binder.documents(clientId: clientId, options: options, in: records).enumerated().map { index, document in
            var divider = Binder.divider(index + 1, document, in: records, calendar: calendar)
            let file = paper(document).flatMap(PDFDocument.init(data:))
            if file == nil || file?.isLocked == true || file?.pageCount == 0 {
                missing.append(document.description)
                divider +=
                    file?.isLocked == true
                    ? "\n\nThis file has a password of its own and is not in this binder."
                    : "\n\nThis file could not be opened and is not in this binder."
                return (document: document, divider: divider, file: PDFDocument?.none)
            }
            return (document: document, divider: divider, file: file)
        }

        func contents(after frontPages: Int) -> [BinderLine] {
            var next = frontPages + 1
            var lines = [BinderLine(title: "The record", page: next)]
            next += recordPages
            for (index, item) in documents.enumerated() {
                lines.append(BinderLine(title: "\(index + 1). \(item.document.description)", page: next))
                next += 1 + (item.file?.pageCount ?? 0)
            }
            return lines
        }

        // The contents need their own length to know the pages of the rest.
        var front: PDFDocument?
        var lines: [BinderLine] = []
        var length = 1
        for _ in 0..<5 {
            lines = contents(after: length)
            guard let text = Binder.front(clientId: clientId, options: options, contents: lines, in: records, on: day),
                let drawn = pages(text, from: 1)
            else { return nil }
            front = drawn
            if drawn.pageCount == length { break }
            length = drawn.pageCount
        }
        guard let front, front.pageCount == length, let body = pages(record, from: length + 1) else { return nil }

        let binder = PDFDocument()
        func add(_ source: PDFDocument) -> Bool {
            for index in 0..<source.pageCount {
                guard let page = source.page(at: index)?.copy() as? PDFPage else { return false }
                binder.insert(page, at: binder.pageCount)
            }
            return true
        }
        guard add(front), add(body) else { return nil }
        for (item, line) in zip(documents, lines.dropFirst()) {
            guard let divider = pages(item.divider, from: line.page), divider.pageCount == 1, add(divider) else { return nil }
            if let file = item.file, !add(file) { return nil }
        }

        let outline = PDFOutline()
        for (index, line) in lines.enumerated() {
            guard let page = binder.page(at: line.page - 1) else { return nil }
            let entry = PDFOutline()
            entry.label = line.title
            entry.destination = PDFDestination(page: page, at: CGPoint(x: 0, y: page.bounds(for: .mediaBox).maxY))
            outline.insertChild(entry, at: index)
        }
        binder.outlineRoot = outline
        binder.documentAttributes = [PDFDocumentAttribute.titleAttribute: "Client binder", PDFDocumentAttribute.creatorAttribute: "Advocatra"]
        guard let data = binder.dataRepresentation() else { return nil }
        return Result(pdf: data, pages: binder.pageCount, missing: missing)
    }

    private static func pages(_ text: String, from first: Int) -> PDFDocument? {
        LetterRenderer.pdf(text: text, signers: [], title: "Client binder", firstPage: first).flatMap(PDFDocument.init(data:))
    }
}
