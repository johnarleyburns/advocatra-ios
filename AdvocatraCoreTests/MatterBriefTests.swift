// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct MatterBriefTests {
    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.name = "Pat Practitioner"
        records.save(
            try Taxpayer(
                id: "t", type: .individual, name: "Ada Q. Example", taxpayerIdNumber: "900700001",
                address: "12 Sample Street\nAustin, TX 78701", phones: ["(512) 555-0100"], emails: ["ada@example.com"],
                notes: "Prefers email", spouse: Spouse(name: "Bo Example", taxpayerIdNumber: "900700002")))
        records.save(try Taxpayer(id: "u", type: .business, name: "Collection Bakery LLC"))
        records.save(
            try Matter(
                id: "m", taxpayerId: "t", category: .collection, matterType: "Ada's balance due", status: .open,
                taxYears: [2019, 2020, 2021, 2022], openedDate: "2027-01-05",
                notes: "SSN 900-70-0001 or 900700001, EIN 90-7000001. Call Ada at (512) 555-0100 or ada@example.com. "
                    + "Lives at 12 Sample Street, owes 4,250 for 2021. Referred by collection bakery llc.",
                roadmapStop: "lien", formAnswers: ["collection-plan": true]))
        records.save(try CaseTask(id: "k", matterId: "m", title: "Call Bo", dueDate: "2027-01-20", status: .open))
        records.save(
            try Correspondence(
                id: "c", matterId: "m", direction: .inbound, method: .phone, date: "2027-01-06",
                summary: "ADA EXAMPLE called, account 4000 1234 5678 9010", relatedDocumentIds: []))
        return records
    }

    private func brief(notes: Bool, question: String = "What next for Ada?") throws -> String {
        try #require(
            MatterBrief.text(matterId: "m", question: question, includesNotes: notes, in: try records(), today: "2027-01-10"))
    }

    @Test func itSaysWhereTheMatterStands() throws {
        let brief = try brief(notes: false)
        #expect(brief.contains("Tax years: 2019-2022") && brief.contains("Stands at: Notice of federal tax lien"))
        #expect(brief.contains("Form 9465") && !brief.contains("Call [spouse]"))
        #expect(try self.brief(notes: true).contains("- Call [spouse], due in 10 days"))
        #expect(brief.hasPrefix("Question: What next for [client]?"))
    }

    @Test func notesAndTheLogStayUnlessAskedFor() throws {
        #expect(!(try brief(notes: false)).contains("owes"))
        #expect((try brief(notes: true)).contains("owes 4,250 for 2021"))
    }

    @Test func whoItIsIsTakenOut() throws {
        let brief = try brief(notes: true)
        for secret in [
            "Ada", "Example", "Bo ", "900", "7000001", "512", "555", "@", "Sample Street", "Bakery", "4000", "9010",
        ] {
            #expect(brief.range(of: secret, options: .caseInsensitive) == nil, "\(secret) is still in it")
        }
        #expect(brief.contains("(Collection)"), "another client's name does not take out common words")
    }

    @Test func theAnswerIsCheckedBeforeItShows() throws {
        let long = String(repeating: "x", count: 200)
        let answer = try MatterAnswer(reading: Data(#"{"answer":" Ask for it. ","tasks":["Call  the IRS","","\#(long)","b","c","d","e","f","g"]}"#.utf8))
        #expect(answer.answer == "Ask for it." && answer.tasks == ["Call the IRS", "b", "c", "d", "e", "f"])
        #expect(throws: AssistantTrouble.unreadable) { try MatterAnswer(reading: Data("{}".utf8)) }
        #expect(throws: AssistantTrouble.unreadable) { try MatterAnswer(reading: Data(#"{"answer":" ","tasks":[]}"#.utf8)) }
    }

    @Test func onlyTheAssistantsCanBeReached() throws {
        for (address, isReached) in [
            ("https://api.anthropic.com/v1/messages", true), ("http://api.anthropic.com/v1/messages", false),
            ("https://api.anthropic.com.example.com/", false), ("https://example.com/", false),
        ] {
            #expect(AssistantService.reaches(try #require(URL(string: address))) == isReached)
        }
    }
}
