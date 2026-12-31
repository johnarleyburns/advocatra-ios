// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing
@testable import AdvocatraCore

/// What the audit before the release found (2026-12-30).
struct ReleaseAuditTests {
    @Test func aTaskMarkedDoneCanBeFoundAndOpenedAgain() throws {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        records.save(try Matter(id: "m", taxpayerId: "t", category: .collection, matterType: "x", status: .open, openedDate: "2027-01-05"))
        records.save(try CaseTask(id: "a", matterId: "m", title: "Answer the letter", dueDate: "2027-02-01", status: .done))
        records.save(try CaseTask(id: "b", matterId: "m", title: "Call", dueDate: "2027-03-01", status: .done))
        records.save(try CaseTask(id: "c", matterId: "m", title: "Open", dueDate: nil, status: .open))
        records.save(try CaseTask(id: "d", matterId: "other", title: "Elsewhere", dueDate: nil, status: .done))
        #expect(records.doneTasks(matterId: "m").map(\.id) == ["b", "a"])

        records.reopenTask("a")
        #expect(records.openTasks(matterId: "m").map(\.id) == ["a", "c"])
        #expect(records.openTasks(matterId: "m").first?.dueDate == "2027-02-01")
        #expect(records.doneTasks(matterId: "m").map(\.id) == ["b"])
    }

    @Test func aSuggestionFollowsTheMatterAndOwnWordsStay() {
        #expect(Suggestion.next("", was: nil, now: "New") == "New")
        #expect(Suggestion.next("Old", was: "Old", now: "New") == "New")
        #expect(Suggestion.next(" Old ", was: "Old", now: nil) == "")
        #expect(Suggestion.next("My own words", was: "Old", now: "New") == "My own words")
    }

    @Test func theServicesOfALetterFitTheMatter() throws {
        let tax = try Matter(id: "r", taxpayerId: "t", category: .returnPreparation, matterType: "Form 1040", status: .open, openedDate: "2027-01-05")
        let exam = try Matter(id: "e", taxpayerId: "t", category: .examination, matterType: "Office audit", status: .open, openedDate: "2027-01-05")
        #expect(EngagementLetter.suggestedServices(for: tax) == "Prepare your Form 1040.")
        #expect(EngagementLetter.suggestedServices(for: exam) == "Represent you before the IRS in this matter: Office audit.")
    }

    @Test func theTextForDocumentsSaysWhereToSendThemOnce() throws {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        let text = FormText.documents(clientId: "t", in: records).lowercased()
        #expect(text.components(separatedBy: "conversation").count == 2)
    }

    /// Found by the rehearsal in the simulator: a set has another order each time the app starts, so the same records made another file.
    @Test func theSafeguardsAreWrittenInOneOrder() throws {
        let done = Set((0..<12).map { "Safeguard \($0)" })
        let book = PolicyBook(answers: ["Who?": "Me"], done: done, texts: ["wisp": "Text"])
        let data = try JSONEncoder().encode(book)
        let written = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(written["done"] as? [String] == done.sorted())
        #expect(Set(written.keys) == ["answers", "done", "texts", "adopted"])
        #expect(try JSONDecoder().decode(PolicyBook.self, from: data) == book)
    }
}
