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
    }
}
