// SPDX-License-Identifier: AGPL-3.0-only
import PDFKit
import UIKit

/// Everything in the vault is a PDF, so photos and scans become one.
enum PDFMaker {
    private static let page = CGRect(x: 0, y: 0, width: 612, height: 792)

    /// One letter-size page per picture, turned to match it, at about 200 dpi.
    static func pdf(from images: [UIImage]) -> Data? {
        guard !images.isEmpty else { return nil }
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        return renderer.pdfData { context in
            for image in images {
                let sheet =
                    image.size.width > image.size.height
                    ? CGRect(x: 0, y: 0, width: page.height, height: page.width) : page
                context.beginPage(withBounds: sheet, pageInfo: [:])
                let scale = min(sheet.width / image.size.width, sheet.height / image.size.height)
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                let place = CGRect(
                    x: (sheet.width - size.width) / 2, y: (sheet.height - size.height) / 2, width: size.width,
                    height: size.height)
                compressed(image, points: size).draw(in: place)
            }
        }
    }

    /// The bytes themselves when they are a PDF, or a PDF of the picture they hold.
    static func pdf(from data: Data) -> Data? {
        if let document = PDFDocument(data: data), document.pageCount > 0 || document.isLocked { return data }
        return UIImage(data: data).flatMap { pdf(from: [$0]) }
    }

    private static func compressed(_ image: UIImage, points: CGSize) -> UIImage {
        let dots = 200.0 / 72
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let size = CGSize(width: points.width * dots, height: points.height * dots)
        let small = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return small.jpegData(compressionQuality: 0.6).flatMap(UIImage.init(data:)) ?? small
    }
}
