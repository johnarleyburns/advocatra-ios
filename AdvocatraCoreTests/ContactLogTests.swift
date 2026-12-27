// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct ContactLogTests {
    private var chicago: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }

    private func sample() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.name = "Pat Preparer"
        records.practice.firmName = "Example Tax"
        records.save(try Taxpayer(id: "t1", type: .individual, name: "Zed Example", taxpayerIdNumber: "000001234"))
        records.save(
            try Matter(
                id: "m1", taxpayerId: "t1", category: .examination, matterType: "Office audit", status: .open,
                taxYears: [2023, 2024], openedDate: "2027-01-05", notes: "Private note"))
        records.save(
            try Correspondence(
                id: "c1", matterId: "m1", direction: .outbound, method: .phone, date: "2027-01-20",
                summary: "Asked for 30 more days.\nGranted.", party: "Examiner, ID 0000000"))
        records.save(
            try Correspondence(
                id: "c2", matterId: "m1", direction: .inbound, method: .mail, date: "2027-01-08", summary: "Exam letter"))
        records.activity.append(
            ActivityLogEntry(
                id: "a1", matterId: "m1", timestamp: "2027-01-11T03:00:00Z", actor: "practitioner", type: "stage",
                description: "Moved to Gathering records"))
        return records
    }

    @Test func theNewestContactIsFirst() throws {
        #expect(try sample().correspondence(matterId: "m1").map(\.id) == ["c1", "c2"])
        #expect(try sample().correspondence(matterId: "other").isEmpty)
    }

    @Test func aContactCanBeChangedAndDeleted() throws {
        var records = try sample()
        var letter = try #require(records.correspondence.first { $0.id == "c2" })
        letter.summary = "Exam letter, Letter 566"
        records.save(letter)
        #expect(records.correspondence.count == 2)
        #expect(records.correspondence.first { $0.id == "c2" }?.summary == "Exam letter, Letter 566")
        records.deleteCorrespondence("c2")
        #expect(records.correspondence.map(\.id) == ["c1"])
    }

    @Test func aContactIsNamedByItsKindAndDirection() throws {
        let titles = try sample().correspondence(matterId: "m1").map(\.title)
        #expect(titles == ["Call made", "Letter received"])
    }

    @Test func contactsFromOlderBuildsStillOpen() throws {
        let old = #"{"id":"c","matterId":"m","direction":"inbound","method":"fax","date":"2026-01-02","summary":"x","relatedDocumentIds":[]}"#
        let contact = try JSONDecoder().decode(Correspondence.self, from: Data(old.utf8))
        #expect(contact.party == nil)
        #expect(contact.title == "Fax received")
    }

    @Test func theReportTellsTheMatterInOrder() throws {
        let text = try #require(ActivityReport.text(for: "m1", in: try sample(), on: "2027-02-01", calendar: chicago))
        #expect(
            text == """
                Example Tax

                # Activity report
                Client: Zed Example
                Matter: Office audit, 2023, 2024
                Opened: 01/05/2027
                Made on: 02/01/2027

                # 01/08/2027, letter received
                Exam letter

                # 01/10/2027
                Moved to Gathering records

                # 01/20/2027, call made
                With: Examiner, ID 0000000
                Asked for 30 more days. Granted.
                """)
    }

    @Test func theReportLeavesOutNotesAndTaxNumbers() throws {
        let text = try #require(ActivityReport.text(for: "m1", in: try sample(), on: "2027-02-01", calendar: chicago))
        #expect(!text.contains("Private note") && !text.contains("1234"))
        #expect(ActivityReport.text(for: "none", in: try sample(), on: "2027-02-01", calendar: chicago) == nil)
    }
}
