// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

/// An invented client to practice on. It works like any other, and never mixes with the practice.
@Suite struct StudyClientTests {
    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "real", type: .individual, name: "Zed Example"))
        records.save(try Taxpayer(id: "study", type: .individual, name: "Ann Invented", study: true))
        for id in ["real", "study"] {
            records.save(
                try Matter(
                    id: "m-\(id)", taxpayerId: id, category: .collection, matterType: "Balance", status: .open,
                    taxYears: [2023], openedDate: "2027-01-05"))
            records.save(
                try CaseTask(id: "k-\(id)", matterId: "m-\(id)", title: "Call", dueDate: "2027-03-10", status: .open))
        }
        return records
    }

    @Test func itIsListedApartFromTheClients() throws {
        let records = try records()
        #expect(records.clients(matching: "").map(\.id) == ["real"])
        #expect(records.studyClients(matching: "").map(\.id) == ["study"])
        #expect(records.studyClients(matching: "invented").map(\.id) == ["study"])
        #expect(records.studyClients(matching: "zed").isEmpty)
    }

    @Test func itIsNotOnThePracticeRoadmapButHasItsOwn() throws {
        var records = try records()
        #expect(records.roadmapBoard().count == 1)
        #expect(records.roadmapJourney(matterId: "m-study").count == 1)
        records.deleteMatter("m-study")
        #expect(records.roadmapBoard().withoutMatter.isEmpty)
    }

    @Test func itsDeadlinesShowOnlyOnItsOwnPages() throws {
        let records = try records()
        #expect(records.openTasks().map(\.id) == ["k-real"])
        #expect(records.openTasks(taxpayerId: "study").map(\.id) == ["k-study"])
        #expect(records.openTasks(matterId: "m-study").map(\.id) == ["k-study"])
        #expect(DeadlineReminders.plan(for: records, from: "2027-03-10").map(\.text) == ["1 due today"])
    }

    @Test func itIsNeverBilled() throws {
        var records = try records()
        func agreement(_ id: String) throws -> Engagement {
            try Engagement(
                id: "e-\(id)", taxpayerId: id, description: "Help", pricingType: .proBono, status: .active,
                createdAt: "2027-01-05")
        }
        #expect(records.canBeStudy(clientId: "real"))
        records.save(try agreement("study"))
        records.save(try agreement("real"))
        #expect(records.billing.engagements.map(\.id) == ["e-real"])

        // Somebody with fees is a real client, whatever a screen asks for.
        #expect(!records.canBeStudy(clientId: "real"))
        records.save(try Taxpayer(id: "real", type: .individual, name: "Zed Example", study: true))
        #expect(records.taxpayer("real")?.isStudy == false)
    }

    @Test func theFrontPageHelpSpeaksOfRealClients() throws {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "study", type: .individual, name: "Ann Invented", study: true))
        #expect(Help.next(for: .home, in: records) == "Add your first client with + at the top right.")
    }

    @Test func olderClientsAreRealAndTheMarkIsKept() throws {
        let old = Data(#"{"id":"t","type":"individual","name":"Zed","phones":[],"emails":[]}"#.utf8)
        #expect(try !JSONDecoder().decode(Taxpayer.self, from: old).isStudy)
        let records = try records()
        let back = try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records))
        #expect(back.taxpayer("study")?.isStudy == true)
    }
}
