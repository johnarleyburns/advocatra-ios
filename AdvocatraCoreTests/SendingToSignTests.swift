// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing
@testable import AdvocatraCore

/// The owner texted an engagement letter, and neither his signature nor the date was on it (2026-12-31).
struct SendingToSignTests {
    @Test func aLetterGetsHisSignatureBeforeItGoes() {
        #expect(BeforeSending.next(practitionerSigns: true, hasSigned: false, goesToIRS: false) == .sign)
        #expect(BeforeSending.next(practitionerSigns: true, hasSigned: true, goesToIRS: false) == .send)
    }

    /// Form 2848 signed on a screen can only be uploaded, so for fax or mail it goes without his signature.
    @Test func forAFormOfTheIRSHeChooses() {
        #expect(BeforeSending.next(practitionerSigns: true, hasSigned: false, goesToIRS: true) == .ask)
        #expect(BeforeSending.next(practitionerSigns: true, hasSigned: true, goesToIRS: true) == .send)
    }

    @Test func whatOnlyTheClientSignsJustGoes() {
        #expect(BeforeSending.next(practitionerSigns: false, hasSigned: false, goesToIRS: true) == .send)
    }

    @Test func theClientReadsThatHeHasSigned() {
        let signed = FormText.sign(paper: "Engagement letter", client: "Ada", practitioner: "J", hasSigned: true)
        #expect(signed.contains("I have already signed and dated my part."))
        #expect(!FormText.sign(paper: "Engagement letter", client: "Ada", practitioner: "J", hasSigned: false).contains("already signed"))
    }
}

/// The practitioner's own signature is kept, so that he signs with one tap (owner, 2026-12-31). A client's never is.
struct KeptSignatureTests {
    private let drawn = Signature(strokes: [
        [SignaturePoint(x: 0.123456, y: 0.2), SignaturePoint(x: 0.5, y: 0.333333)], [SignaturePoint(x: 0.7, y: 0.1)],
    ])

    @Test func itComesBackFromTheFileAsItWas() throws {
        var records = PracticeRecords.empty
        records.practice.signature = drawn.forKeeping
        let data = try JSONEncoder().encode(records)
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: data) == records)
        #expect(records.practice.signature?.strokes.first?.first == SignaturePoint(x: 0.1235, y: 0.2))
        #expect(records.practice.signature?.isBlank == false)
    }

    @Test func itIsShortInTheFile() throws {
        #expect(String(decoding: try JSONEncoder().encode(drawn.forKeeping), as: UTF8.self) == "[[0.1235,0.2,0.5,0.3333],[0.7,0.1]]")
    }

    @Test func aBrokenOneIsAnErrorAndNotAnotherSignature() {
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(Signature.self, from: Data("[[0.1,0.2,0.3]]".utf8)) }
    }
}
