// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

/// Everything about one client in one file, and what may leave the office.
@Suite struct BinderTests {
    private var chicago: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }

    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.name = "Pat Preparer"
        records.practice.firmName = "Example Tax"
        records.save(
            try Taxpayer(
                id: "t", type: .individual, name: "Zed Example", taxpayerIdNumber: "000001234", phones: ["555-0100"],
                notes: "Client note"))
        records.save(try Taxpayer(id: "u", type: .individual, name: "Other Person"))
        for (id, client) in [("m", "t"), ("n", "t"), ("x", "u")] {
            records.save(
                try Matter(
                    id: id, taxpayerId: client, category: .examination, matterType: "Audit \(id)", status: .open,
                    taxYears: [2023], openedDate: "2027-01-05", notes: "Matter note"))
        }
        func log(
            _ id: String, _ matter: String?, _ day: String, _ time: String?, _ said: String, isPrivate: Bool = false,
            with: ContactRole = .client, party: String? = "Zed", papers: [String] = [], questions: [AskedQuestion] = []
        ) throws {
            records.save(
                try Correspondence(
                    id: id, matterId: matter, direction: .outbound, method: .phone, date: day, summary: said,
                    relatedDocumentIds: papers, party: party, taxpayerId: matter == nil ? "t" : nil, time: time, role: with,
                    questions: questions, isPrivate: isPrivate))
        }
        try log(
            "late", "m", "2027-02-01", "15:05", "Went through the receipts", papers: ["d1"],
            questions: [.init(question: "Did you keep a mileage log?", answer: "Yes, on paper")])
        try log("early", "m", "2027-02-01", "09:30", "Asked for more time", with: .irs, party: "Examiner, ID 0000000")
        try log("advice", "m", "2027-01-20", nil, "Explained the risk", isPrivate: true, papers: ["d3"])
        try log("general", nil, "2027-01-10", nil, "First talk")
        try log("second", "n", "2027-01-15", nil, "About the other audit")
        try log("stranger", "x", "2027-01-15", nil, "Somebody else")
        for (id, client, matter, isPrivate) in [
            ("d1", "t", "m", false), ("d2", "t", "n", false), ("d3", "t", "m", true), ("d4", "u", "x", false), ("d5", "t", nil, false),
        ] as [(String, String, String?, Bool)] {
            records.save(
                CaseDocument(
                    id: id, taxpayerId: client, matterId: matter, type: .notice, taxYear: 2023, description: "Paper \(id)",
                    fileRef: "ref-\(id)", uploadedAt: "2027-01-0\(id.last!)T18:00:00Z", isPrivate: isPrivate ? true : nil))
        }
        return records
    }

    private func text(_ options: BinderOptions, _ records: PracticeRecords? = nil) throws -> String {
        try #require(Binder.record(clientId: "t", options: options, in: records ?? self.records(), calendar: chicago))
    }

    // MARK: The log

    @Test func aClientHasTheContactsOfAllMattersAndOfNone() throws {
        let records = try records()
        #expect(records.correspondence(taxpayerId: "t").map(\.id) == ["late", "early", "advice", "second", "general"])
        #expect(records.correspondence(matterId: "m").map(\.id) == ["late", "early", "advice"])
    }

    @Test func aContactTellsWhoWhenAndWhatWasAsked() throws {
        let text = try text(.init(audience: .ownFile, matterId: nil))
        #expect(
            text.contains(
                """
                # 02/01/2027, 3:05 PM, call made
                With: Zed (client)
                Matter: Audit m, 2023
                Went through the receipts
                Asked: Did you keep a mileage log?
                Answered: Yes, on paper
                Attached: document 1
                """))
        #expect(text.contains("With: Examiner, ID 0000000 (IRS)"))
        let early = try #require(text.range(of: "Asked for more time"))
        #expect(early.lowerBound < (try #require(text.range(of: "Went through the receipts"))).lowerBound)
    }

    @Test func aContactKeepsTheMomentItWasWrittenDown() throws {
        var records = try records()
        var contact = try #require(records.correspondence.first { $0.id == "general" })
        contact.recordedAt = "2027-01-11T03:00:00Z"
        records.save(contact)
        #expect(try text(.init(audience: .outside, matterId: nil), records).contains("Written down: 01/10/2027, 9:00 PM"))
        contact.changedAt = "2027-01-12T18:00:00Z"
        records.save(contact)
        #expect(try text(.init(audience: .outside, matterId: nil), records).contains("Last changed: 01/12/2027, 12:00 PM"))
    }

    @Test func aNoteHasNoDirection() throws {
        let note = try Correspondence(id: "n", matterId: nil, direction: .outbound, method: .note, date: "2027-01-01", summary: "x", taxpayerId: "t")
        #expect(note.title == "Note")
        #expect(ClockTime.american("00:05") == "12:05 AM" && ClockTime.american("12:00") == "12:00 PM" && ClockTime.american("x") == nil)
    }

    @Test func olderContactsOpenAndNewOnesAreKept() throws {
        let old = #"{"id":"c","matterId":"m","direction":"inbound","method":"fax","date":"2026-01-02","summary":"x","relatedDocumentIds":[]}"#
        let contact = try JSONDecoder().decode(Correspondence.self, from: Data(old.utf8))
        #expect(contact.time == nil && !contact.isKeptPrivate && contact.asked.isEmpty)
        let records = try records()
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
    }

    @Test func recordsOfContactOutliveTheirMatterButNotTheirClient() throws {
        var records = try records()
        records.deleteMatter("m")
        #expect(records.correspondence(taxpayerId: "t").count == 5)
        #expect(records.correspondence.first { $0.id == "late" }?.matterId == nil)
        records.deleteClient("t")
        #expect(records.correspondence.map(\.id) == ["stranger"])
    }

    @Test func aDeletedDocumentIsNoLongerAttached() throws {
        var records = try records()
        records.deleteDocument("d1")
        #expect(records.correspondence.first { $0.id == "late" }?.relatedDocumentIds == [])
    }

    // MARK: What may leave the office

    @Test func anOutsiderGetsNothingPrivate() throws {
        let options = BinderOptions(audience: .outside, matterId: nil)
        let text = try text(options)
        for hidden in ["Explained the risk", "Client note", "Matter note", "00-1234", "Other Person", "Somebody else", "555-0100"] {
            #expect(!text.contains(hidden), "\(hidden)")
        }
        #expect(text.contains("•••-••-1234"))
        #expect(Binder.suggested(clientId: "t", matterId: nil, audience: .outside, in: try records()).map(\.id) == ["d1", "d2", "d5"])
        #expect(Binder.leftOut(clientId: "t", options: options, in: try records()) == ["1 private entry", "1 private document"])
    }

    @Test func theOwnFileHasEverythingAndMarksWhatIsPrivate() throws {
        let text = try text(.init(audience: .ownFile, matterId: nil))
        for shown in ["Explained the risk", "Client note", "Matter note", "Private"] { #expect(text.contains(shown), "\(shown)") }
        #expect(!text.contains("000-00-1234"))
        var options = BinderOptions(audience: .ownFile, matterId: nil)
        options.showsFullNumbers = true
        #expect(try self.text(options).contains("000-00-1234"))
        #expect(Binder.suggested(clientId: "t", matterId: nil, audience: .ownFile, in: try records()).count == 4)
    }

    @Test func oneMatterLeavesTheOthersOut() throws {
        let options = BinderOptions(audience: .outside, matterId: "m")
        let text = try text(options)
        #expect(!text.contains("About the other audit") && !text.contains("Audit n") && !text.contains("First talk"))
        #expect(Binder.suggested(clientId: "t", matterId: "m", audience: .outside, in: try records()).map(\.id) == ["d1"])
        #expect(
            Binder.leftOut(clientId: "t", options: options, in: try records())
                == ["1 private entry", "1 private document", "2 entries outside this matter"])
    }

    @Test func theFrontPageSaysWhatItIs() throws {
        let records = try records()
        let contents = [BinderLine(title: "Record of the matter", page: 2), BinderLine(title: "1. Paper d1", page: 5)]
        let outside = try #require(
            Binder.front(clientId: "t", options: .init(audience: .outside, matterId: "m"), contents: contents, in: records, on: "2027-03-01"))
        #expect(
            outside == """
                Example Tax

                # Client binder
                Client: Zed Example
                Matter: Audit m, 2023
                Made on: 03/01/2027
                Records selected from the practitioner's file. This is not the whole file.

                # Contents
                Page 2: Record of the matter
                Page 5: 1. Paper d1
                """)
        let own = try #require(
            Binder.front(clientId: "t", options: .init(audience: .ownFile, matterId: nil), contents: contents, in: records, on: "2027-03-01"))
        #expect(own.contains("The practitioner's own file. It holds private entries. Do not send it out as it is."))
        #expect(Binder.front(clientId: "none", options: .init(audience: .outside, matterId: nil), contents: [], in: records, on: "2027-03-01") == nil)
    }

    // MARK: What is easy to overlook

    @Test func itSaysWhatIsMissing() throws {
        var records = try records()
        records.save(
            try Correspondence(
                id: "nameless", matterId: "m", direction: .outbound, method: .phone, date: "2027-02-02", summary: "Called", role: .irs))
        records.save(
            try Matter(id: "o", taxpayerId: "t", category: .examination, matterType: "Audit o", status: .open, openedDate: "2027-01-05"))
        let gaps = Binder.gaps(clientId: "t", in: records)
        #expect(gaps.contains("Signed engagement letter") && gaps.contains("Copy or check of their ID"))
        #expect(gaps.contains("Who you talked to at the IRS on 02/02/2027"))
        #expect(gaps.contains("Any call, email or note about Audit o"))
        #expect(!gaps.contains { $0.contains("Audit m") })
    }

    // MARK: Other ways out

    @Test func privateEntriesStayOutOfTheReportAndTheAssistant() throws {
        let records = try records()
        let report = try #require(ActivityReport.text(for: "m", in: records, on: "2027-03-01", calendar: chicago))
        #expect(!report.contains("Explained the risk") && report.contains("Asked: Did you keep a mileage log?"))
        let brief = try #require(MatterBrief.text(matterId: "m", question: "x", includesNotes: true, in: records, today: "2027-03-01"))
        #expect(!brief.contains("Explained the risk") && brief.contains("receipts"))
    }
}
