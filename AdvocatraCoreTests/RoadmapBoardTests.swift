// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

@Suite struct RoadmapBoardTests {
    private func records() throws -> VaultRecords {
        var records = VaultRecords.empty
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
        #expect(stops.dropLast().allSatisfy { Roadmap.line(of: $0, in: category) != .done })
        #expect(stops.last.map { Roadmap.line(of: $0, in: category) } == .done)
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

    @Test func oneClientSeesTheirWholeWay() throws {
        let lines = try records().roadmapBoard(taxpayerId: "t2").lines
        #expect(lines.map(\.kind) == [.preparation, .processing, .exam, .done])
        #expect(lines[0].stations.map(\.stop.id) == ["documents", "preparing", "questions", "review", "signature", "ready"])
        #expect(lines[0].stations.map(\.isPassed) == [true, true, true, false, false, false])
        #expect(lines[0].stations[3].entries.map(\.id) == ["m2"])
        #expect(lines[3].stations.count == 1, "the end of the line is one stop, whatever the matter")
    }

    @Test func aStopIsPassedOnlyWhenEveryMatterIsPastIt() throws {
        var records = try records()
        records.save(
            try Matter(
                id: "m5", taxpayerId: "t2", category: .returnPreparation, matterType: "Older", status: .open,
                openedDate: "2027-01-05", roadmapStop: "preparing"))
        let line = records.roadmapBoard(taxpayerId: "t2").lines[0]
        #expect(line.stations.prefix(4).map(\.isPassed) == [true, false, false, false])
    }

    @Test func progressRunsFromStartToEnd() throws {
        var matter = try #require(try records().matter("m2"))
        #expect(Roadmap.progress(of: matter).index == 3)
        #expect(Roadmap.progress(of: matter).count == 10)
        matter.roadmapStop = nil
        #expect(Roadmap.progress(of: matter).index == 0)
    }
}
