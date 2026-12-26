// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct PracticeRecordsTests {
    private func sample() throws -> VaultRecords {
        var records = VaultRecords.empty
        records.save(try Taxpayer(id: "t1", type: .individual, name: "Zed Example"))
        records.save(try Taxpayer(id: "t2", type: .business, name: "acme example llc"))
        records.save(
            try Matter(
                id: "m1", taxpayerId: "t1", category: .examination, matterType: "Office audit", status: .open,
                taxYears: [2023], openedDate: "2027-01-05"))
        records.save(
            try Matter(
                id: "m2", taxpayerId: "t2", category: .returnPreparation, matterType: "Form 1120-S",
                status: .open, taxYears: [2026], openedDate: "2027-01-05"))
        records.save(try CaseTask(id: "k1", matterId: "m1", title: "Send records", dueDate: "2027-02-01", status: .open))
        records.save(try CaseTask(id: "k2", matterId: "m2", title: "Ask for K-1", dueDate: "2027-01-10", status: .open))
        records.save(try CaseTask(id: "k3", matterId: "m2", title: "Someday", status: .open))
        records.save(try CaseTask(id: "k4", matterId: "m2", title: "Old", dueDate: "2027-01-01", status: .done))
        return records
    }

    @Test func savingTheSameIdReplaces() throws {
        var records = try sample()
        records.save(try Taxpayer(id: "t1", type: .individual, name: "Zed Renamed"))
        #expect(records.taxpayers.count == 2)
        #expect(records.taxpayer("t1")?.name == "Zed Renamed")
    }

    @Test func clientsAreInNameOrderWhateverTheCase() throws {
        #expect(try sample().clients(matching: "").map(\.id) == ["t2", "t1"])
    }

    @Test func searchFindsANameOrAMatter() throws {
        let records = try sample()
        #expect(records.clients(matching: "zed").map(\.id) == ["t1"])
        #expect(records.clients(matching: "1120").map(\.id) == ["t2"])
        #expect(records.clients(matching: "nobody").isEmpty)
    }

    @Test func openTasksComeSoonestFirstAndUndatedLast() throws {
        #expect(try sample().openTasks().map(\.id) == ["k2", "k1", "k3"])
        #expect(try sample().openTasks(taxpayerId: "t1").map(\.id) == ["k1"])
    }

    @Test func tasksOfAClosedMatterAreNotOpenWork() throws {
        var records = try sample()
        records.close(matterId: "m2", on: "2027-03-01", entryId: "a1", at: "2027-03-01T12:00:00Z")
        #expect(records.openTasks().map(\.id) == ["k1"])
        #expect(records.matter("m2")?.status == .closed)
        #expect(records.matter("m2")?.closedDate == "2027-03-01")
        #expect(records.activity(matterId: "m2").map(\.description) == ["Closed"])
    }

    @Test func aClosedMatterCanBeReopened() throws {
        var records = try sample()
        records.close(matterId: "m2", on: "2027-03-01", entryId: "a1", at: "2027-03-01T12:00:00Z")
        records.reopen(matterId: "m2", entryId: "a2", at: "2027-03-02T12:00:00Z")
        #expect(records.matter("m2")?.status == .open)
        #expect(records.matter("m2")?.closedDate == nil)
        #expect(records.activity(matterId: "m2").map(\.description) == ["Reopened", "Closed"])
    }

    @Test func movingAlongTheRoadmapIsWrittenDown() throws {
        var records = try sample()
        let stop = Roadmap.stops(for: .examination)[2]
        records.move(matterId: "m1", to: stop, entryId: "a1", at: "2027-01-06T15:00:00Z")
        #expect(records.matter("m1").map(Roadmap.current(of:)) == stop)
        #expect(records.activity(matterId: "m1").first?.description == "Moved to \(stop.title)")

        // Tapping the stop it is at already adds nothing.
        records.move(matterId: "m1", to: stop, entryId: "a2", at: "2027-01-06T15:01:00Z")
        #expect(records.activity.count == 1)
    }

    @Test func changingTheKindOfMatterStartsItsNewRoadmap() throws {
        var records = try sample()
        records.move(
            matterId: "m1", to: Roadmap.stops(for: .examination)[2], entryId: "a1", at: "2027-01-06T15:00:00Z")
        var matter = try #require(records.matter("m1"))
        matter.category = .appeals
        records.save(matter)
        #expect(records.matter("m1")?.roadmapStop == nil)
    }

    @Test func deletingAClientTakesEverythingOfTheirsAndNothingElse() throws {
        var records = try sample()
        records.move(
            matterId: "m1", to: Roadmap.stops(for: .examination)[1], entryId: "a1", at: "2027-01-06T15:00:00Z")
        records.documents = [
            CaseDocument(
                id: "d1", taxpayerId: "t1", matterId: "m1", type: .notice, description: "Letter",
                encryptedObjectRef: "r1", uploadedAt: "2027-01-05T10:00:00Z")
        ]
        records.deleteClient("t1")
        #expect(records.taxpayers.map(\.id) == ["t2"])
        #expect(records.matters.map(\.id) == ["m2"])
        #expect(records.tasks.map(\.id) == ["k2", "k3", "k4"])
        #expect(records.documents.isEmpty)
        #expect(records.activity.isEmpty)
    }

    @Test func deletingAMatterKeepsTheClientAndTheirDocuments() throws {
        var records = try sample()
        records.documents = [
            CaseDocument(
                id: "d1", taxpayerId: "t1", matterId: "m1", type: .notice, description: "Letter",
                encryptedObjectRef: "r1", uploadedAt: "2027-01-05T10:00:00Z")
        ]
        records.deleteMatter("m1")
        #expect(records.taxpayer("t1") != nil)
        #expect(records.tasks.allSatisfy { $0.matterId != "m1" })
        #expect(records.documents.map(\.matterId) == [nil])
    }
}
