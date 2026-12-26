// SPDX-License-Identifier: AGPL-3.0-only
//
// The blank forms in Resources are the IRS's own files, unchanged, from
// https://www.irs.gov/pub/irs-pdf/f2848.pdf and f8821.pdf (both Rev. January
// 2021, fetched 2026-12-25). Works of the US government have no copyright.
import AdvocatraCore
import CoreGraphics
import Foundation

extension AuthorizationKind {
    /// The blank form's file name in Resources, without `.pdf`.
    public var blankName: String { self == .form2848 ? "f2848" : "f8821" }
}

public enum FormRenderer {
    /// The official pages with the entries drawn on them. The result is flat:
    /// nothing in it can be edited as a field after signing.
    public static func pdf(_ form: AuthorizationForm, blank: URL) -> Data? {
        guard let blank = CGPDFDocument(blank as CFURL) else { return nil }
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
}
