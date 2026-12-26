// SPDX-License-Identifier: AGPL-3.0-only
//
// The blank forms in Resources are the IRS's own files, unchanged, from
// https://www.irs.gov/pub/irs-pdf/f2848.pdf and f8821.pdf (both Rev. January
// 2021, fetched 2026-12-25). Works of the US government have no copyright.
import AdvocatraCore
import CoreGraphics
import Foundation

public enum FormRenderer {
    /// The official pages with the entries drawn on them. The result is flat:
    /// nothing in it can be edited as a field after signing.
    public static func pdf(_ form: AuthorizationForm) -> Data? {
        guard let blank = blank(form.kind) else { return nil }
        let entries = form.entries()
        return PDFWriter.make(title: form.kind.rawValue) { writer in
            for number in 1...blank.numberOfPages {
                guard let page = blank.page(at: number) else { continue }
                var bounds = page.getBoxRect(.mediaBox)
                writer.context.beginPage(mediaBox: &bounds)
                writer.context.drawPDFPage(page)
                for entry in entries where entry.page == number - 1 {
                    switch entry.content {
                    case let .text(rows): writer.rows(rows, in: entry.box)
                    case .check: writer.check(in: entry.box)
                    case let .signature(signature): writer.ink(signature, in: entry.box)
                    }
                }
                writer.context.endPage()
            }
        }
    }

    static func blank(_ kind: AuthorizationKind) -> CGPDFDocument? {
        let name = kind == .form2848 ? "f2848" : "f8821"
        return Bundle.module.url(forResource: name, withExtension: "pdf").flatMap { CGPDFDocument($0 as CFURL) }
    }
}
