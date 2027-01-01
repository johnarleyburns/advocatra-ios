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
        // How it is encrypted stands there in the open. AES, not the old RC4.
        let plain = String(decoding: locked, as: UTF8.self)
        let about = plain.range(of: "/Standard").map { String(plain[$0.lowerBound...].prefix(600)) + String(plain[..<$0.lowerBound].suffix(600)) } ?? ""
        #expect(about.contains("AESV"), "\(about.filter { $0.isASCII && !$0.isNewline })")
    }
}
