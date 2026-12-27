// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CoreGraphics
import CoreText
import Foundation

/// Draws the entries of a draft on the official blank.
public enum FormFiller {
    public struct Result: Sendable {
        public let pdf: Data
        /// Entries that had to be made too small to read well. They are not cut off.
        public let crowded: [String]
    }

    private static let largest: CGFloat = 9
    private static let smallest: CGFloat = 5.5

    public static func fill(_ map: FormMap, values: [String: String], title: String, blank: URL) -> Result? {
        guard let blank = CGPDFDocument(blank as CFURL), blank.numberOfPages == map.pages else { return nil }
        var crowded: [String] = []
        let filled = map.fields.filter { !(values[$0.id] ?? "").isEmpty }
        let pdf = PDFWriter.make(title: title) { writer in
            for number in 1...blank.numberOfPages {
                guard let page = blank.page(at: number) else { continue }
                var bounds = page.getBoxRect(.mediaBox)
                writer.context.beginPage(mediaBox: &bounds)
                writer.context.saveGState()
                writer.context.drawPDFPage(page)
                writer.context.restoreGState()
                for field in filled {
                    for place in field.boxes where place.page == number - 1 {
                        if !draw(values[field.id] ?? "", of: field, in: place.box, writer), !crowded.contains(field.id) {
                            crowded.append(field.id)
                        }
                    }
                }
                writer.context.endPage()
            }
        }
        return pdf.map { Result(pdf: $0, crowded: crowded) }
    }

    /// Whether the entry fits at a size that can be read.
    private static func draw(_ value: String, of field: FormField, in box: FormBox, _ writer: PDFWriter) -> Bool {
        if field.kind == .check {
            writer.check(in: box)
            return true
        }
        if field.comb == true, let cells = field.max, cells > 0, value.count <= cells {
            let width = box.width / Double(cells)
            let size = min(largest, box.height - 1)
            for (index, character) in value.enumerated() {
                let letter = String(character)
                let inset = (width - PDFWriter.width(PDFWriter.line(letter, size: size))) / 2
                writer.text(letter, x: box.x + width * Double(index) + inset, y: middle(of: box, size), size: size)
            }
            return true
        }

        var size = max(min(largest, box.height - 1), smallest)
        var rows = split(value, size: size, field: field, box: box)
        while !fits(rows, size, box), size > 1 {
            size -= 0.5
            rows = split(value, size: size, field: field, box: box)
        }
        for (index, row) in rows.enumerated() {
            let x = field.right == true ? box.x + box.width - 2 - PDFWriter.width(PDFWriter.line(row, size: size)) : box.x + 2
            let y =
                field.lines == true && box.height > 2 * size
                ? box.y + box.height - size - Double(index) * (size + 1.5) : middle(of: box, size)
            writer.text(row, x: x, y: y, size: size)
        }
        return size >= smallest
    }

    private static func middle(of box: FormBox, _ size: CGFloat) -> CGFloat { box.y + (box.height - size * 0.7) / 2 }

    private static func split(_ value: String, size: CGFloat, field: FormField, box: FormBox) -> [String] {
        let paragraphs = value.split(whereSeparator: \.isNewline).map(String.init)
        guard field.lines == true, box.height > 2 * size else { return [paragraphs.joined(separator: ", ")] }
        return paragraphs.flatMap { InvoiceRenderer.wrap($0, width: box.width - 4, size: size) }
    }

    private static func fits(_ rows: [String], _ size: CGFloat, _ box: FormBox) -> Bool {
        rows.allSatisfy { PDFWriter.width(PDFWriter.line($0, size: size)) <= box.width - 4 }
            && (rows.count == 1 ? size <= box.height + 1 : Double(rows.count) * (size + 1.5) <= box.height + 1)
    }
}
