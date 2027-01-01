// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import PDFKit
import Testing

@testable import AdvocatraForms

@Suite struct PDFLockTests {
    @Test func onlyThePasswordOpensIt() throws {
        let pdf = try #require(LetterRenderer.pdf(text: "A letter about 2023.", signers: []))
        let locked = try #require(PDFLock.lock(pdf, password: "7KQ2-M4TX-9RWD"))
        let paper = try #require(PDFDocument(data: locked))
        #expect(paper.isLocked)
        #expect(!paper.unlock(withPassword: "7KQ2-M4TX-9RWE"))
        #expect(paper.unlock(withPassword: "7KQ2-M4TX-9RWD"))
        #expect(paper.string?.contains("A letter about 2023.") == true)
        #expect(locked.range(of: Data("A letter about".utf8)) == nil)
        // How it is encrypted stands there in the open: 128 bits, the most that Apple's PDFKit offers. It is RC4 and not AES (seen 2027-01-01),
        // so what protects it is a long random password.
        let plain = String(decoding: locked.filter { (32...126).contains($0) }, as: UTF8.self)
        let about = plain.range(of: "/Standard", options: .backwards).map { String(plain[..<$0.upperBound].suffix(400)) } ?? "nothing"
        #expect(about.contains("/Length 128"), "\(about)")
    }
}
