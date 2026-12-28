// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CoreGraphics
import CoreText
import Foundation

public struct LetterSigner: Sendable, Equatable {
    public var name: String
    /// Under the name, such as "Member, Example LLC".
    public var caption: String
    public var mark: SignedMark?

    public init(name: String, caption: String, mark: SignedMark?) {
        self.name = name
        self.caption = caption
        self.mark = mark
    }
}

public enum LetterRenderer {
    private static let side: CGFloat = 72
    private static let margin: CGFloat = 60
    private static let bodyWidth: CGFloat = 468
    private static let blockHeight: CGFloat = 104
    private static var body: CGRect { CGRect(x: side, y: margin, width: bodyWidth, height: 792 - 2 * margin) }

    /// The letter on as many pages as it needs. The signatures always share a page
    /// with the end of the text, so that a signed page says what was signed.
    /// `firstPage` is for a part of something longer: its pages go on from there.
    public static func pdf(text: String, signers: [LetterSigner], title: String = "Engagement letter", firstPage: Int? = nil) -> Data? {
        let blockHeight = signers.isEmpty ? 0 : Self.blockHeight
        guard var frames = frames(text), let last = frames.last else { return nil }
        if bottom(of: last, in: body) - blockHeight < margin {
            let (start, end) = closing(of: text)
            guard let first = self.frames(start), let second = self.frames(end) else { return nil }
            frames = first + second
        }
        guard let end = frames.last.map({ bottom(of: $0, in: body) }), end - blockHeight >= margin else { return nil }

        return PDFWriter.make(title: title) { writer in
            for (index, frame) in frames.enumerated() {
                writer.context.beginPDFPage(nil)
                writer.context.textMatrix = .identity
                CTFrameDraw(frame, writer.context)
                if index == frames.count - 1 { sign(signers, below: end, writer) }
                writer.text(firstPage.map { "Page \($0 + index)" } ?? "Page \(index + 1) of \(frames.count)", x: side, y: 36, size: 8)
                writer.context.endPDFPage()
            }
        }
    }

    /// The text before its last section or paragraph, and that part.
    static func closing(of text: String) -> (String, String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let cut =
            trimmed.range(of: "\n# ", options: .backwards).flatMap { found in
                // A last section too long to share a page with the signatures gives only its last paragraph.
                trimmed.distance(from: found.lowerBound, to: trimmed.endIndex) < 1_500 ? found : nil
            } ?? trimmed.range(of: "\n", options: .backwards)
        guard let cut else { return ("", trimmed) }
        let start = trimmed.index(after: cut.lowerBound)
        return (String(trimmed[..<cut.lowerBound]), String(trimmed[start...]))
    }

    private static func frames(_ text: String) -> [CTFrame]? {
        let styled = styled(text)
        let framesetter = CTFramesetterCreateWithAttributedString(styled)
        let length = CFAttributedStringGetLength(styled)
        var frames: [CTFrame] = []
        var start = 0
        while start < length {
            let frame = CTFramesetterCreateFrame(
                framesetter, CFRange(location: start, length: 0), CGPath(rect: body, transform: nil), nil)
            let shown = CTFrameGetVisibleStringRange(frame).length
            guard shown > 0 else { return nil }
            frames.append(frame)
            start += shown
        }
        return frames
    }

    private static func sign(_ signers: [LetterSigner], below top: CGFloat, _ writer: PDFWriter) {
        let width = bodyWidth / CGFloat(max(signers.count, 1)) - 18
        for (index, signer) in signers.enumerated() {
            let x = side + CGFloat(index) * (width + 36)
            let rule = top - 62
            writer.context.setLineWidth(0.5)
            writer.context.move(to: CGPoint(x: x, y: rule))
            writer.context.addLine(to: CGPoint(x: x + width, y: rule))
            writer.context.strokePath()
            if let mark = signer.mark, !mark.signature.isBlank {
                writer.ink(mark.signature, in: FormBox(x: x + 4, y: rule + 2, width: width - 8, height: 36))
            }
            writer.text(signer.name, x: x, y: rule - 12, size: 10)
            writer.text(signer.caption, x: x, y: rule - 24, size: 9)
            let date = signer.mark.map { CaseDay.american($0.day) } ?? "____________"
            writer.text("Date: \(date)", x: x, y: rule - 38, size: 10)
        }
    }

    private static func bottom(of frame: CTFrame, in body: CGRect) -> CGFloat {
        let count = CFArrayGetCount(CTFrameGetLines(frame))
        guard count > 0 else { return body.maxY }
        var origin = CGPoint.zero
        CTFrameGetLineOrigins(frame, CFRange(location: count - 1, length: 1), &origin)
        return body.minY + origin.y - 4
    }

    /// Lines that begin with "# " are headings.
    private static func styled(_ text: String) -> CFAttributedString {
        let result = NSMutableAttributedString()
        for row in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let heading = row.hasPrefix("# ")
            result.append(
                NSAttributedString(
                    string: (heading ? String(row.dropFirst(2)) : String(row)) + "\n",
                    attributes: [
                        NSAttributedString.Key(kCTFontAttributeName as String): PDFWriter.font(11, bold: heading)
                    ]))
        }
        while result.string.hasSuffix("\n") {
            result.deleteCharacters(in: NSRange(location: result.length - 1, length: 1))
        }
        return result
    }
}
