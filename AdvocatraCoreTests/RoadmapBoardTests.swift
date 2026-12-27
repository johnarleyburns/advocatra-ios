// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

@Suite struct RoadmapBoardTests {
    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        for (id, name) in [("t1", "Zed Example"), ("t2", "Ada Example"), ("t3", "New Example")] {
            records.save(try Taxpayer(id: id, type: .individual, name: name))
        }
        func add(_ id: String, _ client: String, _ category: MatterCategory, _ stop: String?) throws {
            records.save(
                try Matter(
                    id: id, taxpayerId: client, category: category, matterType: "Matter \(id)", status: .open,
                    openedDate: "2027-01-05", roadmapStop: stop))
        }
        try add("m1", "t1", .returnPreparation, "review")
        try add("m2", "t2", .returnPreparation, "review")
        try add("m3", "t2", .examination, "sent")
        try add("m4", "t1", .cdp, "filed")
        records.save(try CaseTask(id: "k", matterId: "m3", title: "Call", dueDate: "2027-02-01", status: .open))
        records.save(try CaseTask(id: "l", matterId: "m3", title: "Write", dueDate: "2027-01-20", status: .open))
        return records
    }

    @Test(arguments: MatterCategory.allCases)
    func everyStopIsOnALineAndOnlyTheLastIsTheEnd(_ category: MatterCategory) {
        let stops = Roadmap.stops(for: category)
        #expect(stops.dropLast().allSatisfy { $0.line != .done })
        #expect(stops.last?.line == .done)
    }

    @Test func everyoneIsAtTheirStopInNameOrder() throws {
        let board = try records().roadmapBoard()
        #expect(board.lines.map(\.kind) == RoadmapLine.allCases)
        let preparation = try #require(board.lines.first { $0.kind == .preparation })
        #expect(preparation.stations.map(\.stop.id) == ["review"])
        #expect(preparation.stations[0].entries.map(\.clientName) == ["Ada Example", "Zed Example"])
        #expect(preparation.count == 2)
        #expect(board.lines.first { $0.kind == .appeals }?.stations.flatMap(\.entries).map(\.id) == ["m4"])
        #expect(board.lines.first { $0.kind == .litigation }?.stations.isEmpty == true)
    }

    @Test func aWideScreenGetsTheLinesInColumns() throws {
        let board = try records().roadmapBoard()
        #expect(board.columns(1) == [board.lines])
        for count in 2...3 {
            let columns = board.columns(count)
            #expect(columns.count == count && columns.allSatisfy { !$0.isEmpty })
            #expect(columns.flatMap { $0 } == board.lines, "none is lost and the order stays")
        }
        #expect(PracticeRecords.empty.roadmapBoard().columns(2).flatMap { $0 }.count == RoadmapLine.allCases.count)
    }

    @Test func theSoonestDeadlineTravelsWithTheClient() throws {
        let exam = try records().roadmapBoard().lines.first { $0.kind == .exam }
        #expect(exam?.stations.first?.entries.first?.nextDue == "2027-01-20")
    }

    @Test func nobodyIsLostWithoutAnOpenMatter() throws {
        var records = try records()
        #expect(records.roadmapBoard().withoutMatter.map(\.id) == ["t3"])
        records.close(matterId: "m2", on: "2027-02-01", entryId: "a", at: "2027-02-01T10:00:00Z")
        records.close(matterId: "m3", on: "2027-02-01", entryId: "b", at: "2027-02-01T10:00:00Z")
        let board = records.roadmapBoard()
        #expect(board.withoutMatter.map(\.id) == ["t2", "t3"])
        #expect(board.count == 2)
    }

    @Test func itCanShowOnlyWhoIsWaitingForMe() throws {
        let records = try records()
        #expect(records.roadmapBoard(waitingOn: [.client]).count == 2)
        #expect(records.roadmapBoard(waitingOn: [.irs, .court]).count == 2)
        #expect(records.roadmapBoard(waitingOn: [.me]).count == 0)
        #expect(records.roadmapBoard(waitingOn: [.me]).withoutMatter.isEmpty, "a filter is about matters")
    }

    @Test func aMattersWayShowsWhatIsBehindAndTheUsualWayAhead() throws {
        var records = try records()
        for id in ["preparing", "review"] {
            records.move(
                matterId: "m2", to: try #require(Roadmap.stop(id, in: .returnPreparation)), entryId: id,
                at: "2027-01-06T00:00:00Z")
        }
        let lines = records.roadmapJourney(matterId: "m2").lines
        #expect(lines.map(\.kind) == [.preparation, .processing, .done])
        #expect(lines[0].stations.map(\.stop.id) == ["preparing", "review", "signature", "ready", "filed"])
        #expect(lines[0].stations.map(\.isPassed) == [true, false, false, false, false])
        #expect(lines[0].stations[1].entries.map(\.id) == ["m2"])
        #expect(lines.dropFirst().flatMap(\.stations).allSatisfy { $0.entries.isEmpty && !$0.isPassed })
    }

    @Test(arguments: MatterCategory.allCases)
    func aWayWithEveryStopHasEachOnceAndLinesThatCanBeToldApart(_ category: MatterCategory) throws {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada"))
        records.save(
            try Matter(
                id: "m", taxpayerId: "t", category: category, matterType: "x", status: .open,
                openedDate: "2027-01-05", taxCourtDetails: TaxCourtDetails()))
        let lines = records.roadmapJourney(matterId: "m", everyStop: true).lines
        #expect(lines.flatMap(\.stations).map(\.stop) == Roadmap.stops(for: category))
        #expect(Set(lines.map(\.id)).count == lines.count)
        #expect(records.roadmapJourney(matterId: "m").lines.last?.kind == .done || category == .returnPreparation)
    }

    @Test func theWholeMapHasEveryStopEvenWhereNobodyStands() throws {
        let board = try records().roadmapBoard(everyStop: true)
        let count = MatterCategory.allCases.reduce(0) { $0 + Roadmap.stops(for: $1).count }
        #expect(board.lines.reduce(0) { $0 + $1.stations.count } == count)
        #expect(Set(board.lines.flatMap(\.stations).map(\.id)).count == count)
        #expect(try board.count == records().roadmapBoard().count)
    }
}
