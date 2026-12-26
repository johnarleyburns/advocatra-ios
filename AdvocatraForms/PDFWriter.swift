// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CoreGraphics
import CoreText
import Foundation

/// Draws text and ink into a PDF. Coordinates are PDF points from the bottom left.
struct PDFWriter {
    let context: CGContext

    static func make(title: String, _ draw: (PDFWriter) -> Void) -> Data? {
        let data = NSMutableData()
        var bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let info = [kCGPDFContextTitle: title, kCGPDFContextCreator: "Advocatra"] as CFDictionary
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &bounds, info)
        else { return nil }
        draw(PDFWriter(context: context))
        context.closePDF()
        return data as Data
    }

    static func font(_ size: CGFloat, bold: Bool = false) -> CTFont {
        CTFontCreateWithName((bold ? "Helvetica-Bold" : "Helvetica") as CFString, size, nil)
    }

    static func line(_ text: String, size: CGFloat, bold: Bool = false) -> CTLine {
        let attributes = [kCTFontAttributeName: font(size, bold: bold)] as CFDictionary
        return CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, text as CFString, attributes))
    }

    static func width(_ line: CTLine) -> CGFloat { CTLineGetTypographicBounds(line, nil, nil, nil) }

    func text(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, bold: Bool = false) {
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: x, y: y)
        CTLineDraw(Self.line(text, size: size, bold: bold), context)
    }

    /// The largest size up to 9 points at which every row fits the box.
    func rows(_ rows: [String], in box: FormBox) {
        let size = Self.size(for: rows, in: box)
        let leading = min(size + 2, box.height / Double(rows.count))
        // One row sits on the box's bottom line, as writing would; more fill it from the top.
        let first = rows.count == 1 ? box.y + 3 : box.y + 3 + leading * Double(rows.count - 1)
        for (index, row) in rows.enumerated() {
            text(row, x: box.x + 2, y: first - leading * Double(index), size: size)
        }
    }

    static func size(for rows: [String], in box: FormBox) -> CGFloat {
        let widest = rows.map { width(line($0, size: 9)) }.max() ?? 0
        let room = box.width - 4
        return widest > room ? 9 * room / widest : 9
    }

    func ink(_ signature: Signature, in box: FormBox) {
        context.saveGState()
        context.setLineWidth(1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setStrokeColor(CGColor(gray: 0, alpha: 1))
        for stroke in signature.strokes(fitting: box) {
            guard let start = stroke.first else { continue }
            context.move(to: CGPoint(x: start.x, y: start.y))
            for point in stroke.dropFirst() { context.addLine(to: CGPoint(x: point.x, y: point.y)) }
            if stroke.count == 1 { context.addLine(to: CGPoint(x: start.x + 0.1, y: start.y)) }
        }
        context.strokePath()
        context.restoreGState()
    }

    func check(in box: FormBox) {
        context.saveGState()
        context.setLineWidth(1.2)
        context.setStrokeColor(CGColor(gray: 0, alpha: 1))
        let rect = CGRect(x: box.x, y: box.y, width: box.width, height: box.height).insetBy(dx: 1.5, dy: 1.5)
        context.move(to: CGPoint(x: rect.minX, y: rect.minY))
        context.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        context.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        context.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        context.strokePath()
        context.restoreGState()
    }
}
