// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct FirstStepsTests {
    private func records(matter: Bool = false, source: String? = nil) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example", sourceId: source))
        if matter {
            records.save(
                try Matter(
                    id: "m", taxpayerId: "t", category: .collection, matterType: "Balance due", status: .open,
                    openedDate: "2027-01-05"))
        }
        return records
    }

    // MARK: Where clients come from

    @Test func aNewPracticeHasSourcesToChooseFrom() throws {
        let names = PracticeRecords.empty.clientSources.map(\.name)
        #expect(names == ["Tax clinic", "Internal referral", "External referral"])
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: Data("{}".utf8)).clientSources.count == 3)
    }

    @Test func sourcesAreAddedRenamedAndCounted() throws {
        var records = try records(source: "tax-clinic")
        records.save(ClientSource(id: "s", name: "County bar"))
        #expect(records.clientSources.map(\.name) == ["Tax clinic", "Internal referral", "External referral", "County bar"])
        records.save(ClientSource(id: "tax-clinic", name: "University tax clinic"))
        #expect(records.source(of: "t")?.name == "University tax clinic")
        #expect(records.clientCount(sourceId: "tax-clinic") == 1 && records.clientCount(sourceId: "s") == 0)
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
    }

    @Test func aSourceInUseIsKept() throws {
        var records = try records(source: "tax-clinic")
        let (kept, deleted) = (records.deleteSource("tax-clinic"), records.deleteSource("internal-referral"))
        #expect(!kept && deleted)
        #expect(records.clientSources.map(\.id) == ["tax-clinic", "external-referral"])
    }

    @Test func deletingEverySourceLeavesNone() throws {
        var records = try records()
        for source in records.clientSources { records.deleteSource(source.id) }
        #expect(records.clientSources.isEmpty)
    }

    @Test func clientsAreFoundByTheirSource() throws {
        #expect(try records(source: "tax-clinic").clients(matching: "clinic").map(\.id) == ["t"])
        #expect(try records().clients(matching: "clinic").isEmpty)
    }

    // MARK: Opening a matter where it already stands

    @Test func aMatterCanBeginPartWay() throws {
        var records = try records()
        let lien = try #require(Roadmap.stops(for: .collection).first { $0.id == "lien" })
        try records.open(
            NewMatter(category: .collection, title: " ", years: "2019, 2021-2022", stop: "lien"), id: "m", clientId: "t",
            on: "2027-01-05", entryId: "a", at: "2027-01-05T10:00:00Z")
        let matter = try #require(records.matter("m"))
        #expect(matter.taxYears == [2019, 2021, 2022])
        #expect(matter.matterType == "Collection", "a matter without a name takes its kind")
        #expect(Roadmap.current(of: matter) == lien)
        #expect(records.activity(matterId: "m").map(\.description) == ["Moved to \(lien.title)"])
    }

    @Test func theFirstStopNeedsNoHistory() throws {
        var records = try records()
        try records.open(
            NewMatter(category: .collection, title: "Balance due", years: "", stop: nil), id: "m", clientId: "t",
            on: "2027-01-05", entryId: "a", at: "2027-01-05T10:00:00Z")
        #expect(records.activity(matterId: "m").isEmpty && records.matter("m")?.matterType == "Balance due")
    }

    @Test func wrongYearsAreSaidAndNothingIsSaved() throws {
        var records = try records()
        #expect(throws: CaseValidationError.self) {
            try records.open(
                NewMatter(category: .collection, title: "x", years: "last year", stop: nil), id: "m", clientId: "t",
                on: "2027-01-05", entryId: "a", at: "2027-01-05T10:00:00Z")
        }
        #expect(records.matters.isEmpty)
    }

    // MARK: Help

    @Test func helpSaysWhatToDoNext() throws {
        #expect(Help.next(for: .home, in: .empty) == "Add your first client with + at the top right.")
        #expect(Help.next(for: .home, in: try records())?.contains("matter") == true)
        #expect(Help.next(for: .client("t"), in: try records())?.contains("New Matter") == true)
        #expect(Help.next(for: .matter("m"), in: try records(matter: true))?.contains("Balance due notice") == true)
        #expect(Help.next(for: .client("gone"), in: .empty) == nil)
    }

    @Test func everyScreenHasHelp() {
        for topic in [HelpTopic.home, .client("t"), .matter("m"), .roadmap, .form, .settings] {
            let entries = Help.entries(for: topic)
            #expect(!entries.isEmpty)
            #expect(entries.allSatisfy { !$0.question.isEmpty && !$0.answer.isEmpty })
        }
        #expect(Help.entries(for: .client("t")).contains { $0.question.contains("tax year") })
        #expect(Help.entries(for: .home).contains { $0.question.contains("roadmap") })
    }
}
