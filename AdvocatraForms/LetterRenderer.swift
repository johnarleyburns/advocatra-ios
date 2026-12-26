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
    private static let margin: CGFloat = 72
    private static let bodyWidth: CGFloat = 468
    private static let blockHeight: CGFloat = 110

    /// The letter on as many pages as it needs, with the signatures kept together after it.
    public static func pdf(text: String, signers: [LetterSigner]) -> Data? {
        let framesetter = CTFramesetterCreateWithAttributedString(styled(text))
        let body = CGRect(x: margin, y: margin, width: bodyWidth, height: 792 - 2 * margin)
        var frames: [CTFrame] = []
        var start = 0
        let length = CFAttributedStringGetLength(styled(text))
        while start < length {
            let frame = CTFramesetterCreateFrame(
                framesetter, CFRange(location: start, length: 0), CGPath(rect: body, transform: nil), nil)
            let shown = CTFrameGetVisibleStringRange(frame).length
            guard shown > 0 else { return nil }
            frames.append(frame)
            start += shown
        }
        let end = frames.last.map { bottom(of: $0, in: body) } ?? body.maxY
        let fits = end - blockHeight >= margin
        let pages = frames.count + (fits && !frames.isEmpty ? 0 : 1)

        return PDFWriter.make(title: "Engagement letter") { writer in
            for page in 0..<pages {
                writer.context.beginPDFPage(nil)
                if page < frames.count {
                    writer.context.textMatrix = .identity
                    CTFrameDraw(frames[page], writer.context)
                }
                if page == pages - 1 {
                    sign(signers, below: page < frames.count ? end : body.maxY, writer)
                }
                writer.text("Page \(page + 1) of \(pages)", x: margin, y: 40, size: 8)
                writer.context.endPDFPage()
            }
        }
    }

    private static func sign(_ signers: [LetterSigner], below top: CGFloat, _ writer: PDFWriter) {
        let width = bodyWidth / CGFloat(max(signers.count, 1)) - 18
        for (index, signer) in signers.enumerated() {
            let x = margin + CGFloat(index) * (width + 36)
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
