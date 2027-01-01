// SPDX-License-Identifier: AGPL-3.0-only
import CoreGraphics
import Foundation
import PDFKit

/// A password on a PDF that goes by email. Any PDF reader opens it.
public enum PDFLock {
    /// Nil when the result would open without the password.
    public static func lock(_ pdf: Data, password: String) -> Data? {
        let length = PDFDocumentWriteOption(rawValue: kCGPDFContextEncryptionKeyLength as String)
        guard
            let locked = PDFDocument(data: pdf)?.dataRepresentation(options: [
                PDFDocumentWriteOption.userPasswordOption: password, PDFDocumentWriteOption.ownerPasswordOption: password, length: 128,
            ]), PDFDocument(data: locked)?.isLocked == true
        else { return nil }
        return locked
    }
}
