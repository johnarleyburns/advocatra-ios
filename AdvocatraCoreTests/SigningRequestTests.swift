// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct SigningRequestTests {
    private func paper(_ id: String, waiting: String?) -> CaseDocument {
        CaseDocument(
            id: id, taxpayerId: "walter", matterId: "walter-exam", type: .engagementLetter, description: "Engagement letter",
            fileRef: String(repeating: "b", count: 64), uploadedAt: "2027-01-05T15:00:00Z", isPrivate: true, awaitingSignatureSince: waiting)
    }

    @Test func aLetterThatWasOnlySentIsNotSigned() throws {
        var records = try DemoPractice.records()
        records.documents = []
        records.save(paper("sent", waiting: "2027-01-05"))
        #expect(!records.hasSigned(.engagementLetter, taxpayerId: "walter"))
        #expect(Onboarding.steps(for: "walter", in: records).first { $0.kind == .letter }?.isDone == false)
        #expect(records.waitingForSignature(taxpayerId: "walter").map(\.id) == ["sent"])
        let title = "No signed engagement letter"
        #expect(Circular230.findings(in: records, today: "2027-01-06").contains { $0.title == title && $0.taxpayerId == "walter" })
    }

    @Test func theSignedCopyTakesOver() throws {
        var records = try DemoPractice.records()
        records.documents = []
        records.save(paper("sent", waiting: "2027-01-05"))
        try records.fileSigned("sent", id: "back", fileRef: String(repeating: "c", count: 64), day: "2027-01-07", timestamp: "2027-01-07T15:00:00Z")
        #expect(records.hasSigned(.engagementLetter, taxpayerId: "walter"))
        #expect(records.waitingForSignature(taxpayerId: "walter").isEmpty)
        let back = try #require(records.documents.first { $0.id == "back" })
        #expect(back.description == "Engagement letter, signed copy of 01/07/2027")
        #expect(back.matterId == "walter-exam" && back.type == .engagementLetter && back.isKeptPrivate)
        // What was sent stays as it was.
        #expect(records.documents.contains { $0.id == "sent" })
        #expect(throws: CaseValidationError.self) {
            try records.fileSigned("sent", id: "again", fileRef: "x", day: "2027-01-08", timestamp: "2027-01-08T15:00:00Z")
        }
    }

    @Test func theEmailSaysHowToSign() {
        let email = SigningEmail(paper: "Engagement letter", signer: "Walter Hensley", practice: DemoPractice.practice, isLocked: false, hasTaxNumber: false)
        #expect(email.subject == "Engagement letter for your signature")
        #expect(email.body.hasPrefix("Hello Walter Hensley,"))
        #expect(email.body.contains("engagement letter"))
        #expect(email.body.contains("reply to this email"))
        #expect(email.body.contains("Social Security number"))
        #expect(!email.body.contains("password"))
        #expect(email.body.contains(DemoPractice.practice.name))
    }

    /// Plain email is no place for a tax number, on the way there or back.
    @Test func aFormWithATaxNumberComesBackAnotherWay() {
        let email = SigningEmail(paper: "Form 2848", signer: "Walter Hensley", practice: DemoPractice.practice, isLocked: true, hasTaxNumber: true)
        #expect(email.subject == "Form 2848 for your signature")
        #expect(email.body.contains("password"))
        #expect(email.body.contains("secure"))
        #expect(email.body.contains("Never attach it to a normal email"))
        #expect(email.body.contains(DemoPractice.practice.fax))
        #expect(!email.body.contains("000-"))
    }

    @Test func aPasswordIsEasyToSayAndHardToGuess() {
        let password = PaperPassword(random: Data(0..<8)).text
        #expect(password.count == 14)
        #expect(password.split(separator: "-").map(\.count) == [4, 4, 4])
        #expect(password != PaperPassword(random: Data(8..<16)).text)
        #expect(!password.contains { "ILOU".contains($0) })
    }
}
