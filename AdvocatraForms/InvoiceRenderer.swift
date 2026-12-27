// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CoreGraphics
import CoreText
import Foundation

public enum InvoiceRenderer {
    private static let left: CGFloat = 72
    private static let right: CGFloat = 540
    private static let rowLimit: CGFloat = 330

    /// A plain invoice: who, what, how much is left and how to pay.
    public static func pdf(
        invoice: Invoice, payments: [Payment], client: Taxpayer, practice: PracticeProfile
    ) -> Data? {
        PDFWriter.make(title: "Invoice \(invoice.invoiceNumber)") { writer in
            var y: CGFloat = 720
            var page = 1
            writer.context.beginPDFPage(nil)

            func need(_ height: CGFloat) {
                guard y - height < 72 else { return }
                writer.text("Invoice \(invoice.invoiceNumber), page \(page)", x: left, y: 36, size: 8)
                writer.context.endPDFPage()
                writer.context.beginPDFPage(nil)
                page += 1
                y = 720
            }
            func put(_ text: String, size: CGFloat = 10, bold: Bool = false) {
                need(size + 5)
                writer.text(text, x: left, y: y, size: size, bold: bold)
                y -= size + 5
            }
            func amount(_ text: String, at y: CGFloat, bold: Bool = false) {
                let width = PDFWriter.width(PDFWriter.line(text, size: 10, bold: bold))
                writer.text(text, x: right - width, y: y, size: 10, bold: bold)
            }
            func rule() {
                writer.context.setLineWidth(0.5)
                writer.context.move(to: CGPoint(x: left, y: y + 6))
                writer.context.addLine(to: CGPoint(x: right, y: y + 6))
                writer.context.strokePath()
                y -= 8
            }
            func total(_ label: String, _ cents: Int, bold: Bool = false) {
                need(16)
                writer.text(label, x: 360, y: y, size: 10, bold: bold)
                amount(Cents.text(cents), at: y, bold: bold)
                y -= 16
            }

            put(practice.firmName.isEmpty ? practice.name : practice.firmName, size: 14, bold: true)
            for row in (practice.address + "\n" + practice.phone + "\n" + practice.email).rows { put(row) }
            y -= 14
            put(invoice.status == .void ? "INVOICE \(invoice.invoiceNumber), VOID" : "Invoice \(invoice.invoiceNumber)", size: 14, bold: true)
            put("Date: \(CaseDay.american(invoice.issueDate))")
            put("Due: \(CaseDay.american(invoice.dueDate))")
            y -= 8
            put(client.name, bold: true)
            for row in (client.address ?? "").rows { put(row) }
            y -= 14
            rule()

            for item in invoice.lineItems {
                let hourly = !item.sourceTimeEntryIds.isEmpty
                let rows = wrap(item.description)
                need(CGFloat(rows.count) * 14 + (hourly ? 14 : 0))
                amount(Cents.text(item.amountCents), at: y)
                for row in rows { put(row) }
                if hourly { put("\(hours(item.quantity)) at \(Cents.text(item.rateCents)) per hour", size: 9) }
                y -= 4
            }
            rule()
            let paid = invoiceAmountPaidCents(invoice, payments: payments)
            total("Total", invoiceSubtotalCents(invoice), bold: paid == 0)
            if paid > 0 {
                total("Paid, thank you", -paid)
                total("Balance due", invoiceAmountOutstandingCents(invoice, payments: payments), bold: true)
            }

            if invoice.status != .void, invoiceAmountOutstandingCents(invoice, payments: payments) > 0 {
                y -= 14
                need(80)
                put("How to pay", bold: true)
                if let zelle = practice.zelle, !zelle.isEmpty {
                    put("Zelle: \(zelle). Please write \"Invoice \(invoice.invoiceNumber)\" in the memo.")
                }
                for row in (practice.paymentNote ?? "").rows { for part in wrap(row, width: 468) { put(part) } }
            }
            writer.text("Invoice \(invoice.invoiceNumber), page \(page)", x: left, y: 36, size: 8)
            writer.context.endPDFPage()
        }
    }

    static func hours(_ hours: Double) -> String {
        let hundredths = Int((hours * 100).rounded())
        var text = "\(hundredths / 100)"
        if hundredths % 100 != 0 {
            text += "." + (hundredths % 100 < 10 ? "0" : "") + "\(hundredths % 100)"
            if text.hasSuffix("0") { text.removeLast() }
        }
        return text + (text == "1" ? " hour" : " hours")
    }

    static func wrap(_ text: String, width: CGFloat = rowLimit, size: CGFloat = 10) -> [String] {
        var rows: [String] = []
        for word in text.split(separator: " ") {
            if let last = rows.last, PDFWriter.width(PDFWriter.line(last + " " + word, size: size)) <= width {
                rows[rows.count - 1] = last + " " + word
            } else {
                rows.append(String(word))
            }
        }
        return rows
    }
}

extension String {
    fileprivate var rows: [String] {
        split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}
