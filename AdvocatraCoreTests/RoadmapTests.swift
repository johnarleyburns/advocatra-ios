// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct RoadmapTests {
    @Test(arguments: MatterCategory.allCases)
    func everyKindOfMatterHasARoadmapWithUniqueStops(_ category: MatterCategory) {
        let stops = Roadmap.stops(for: category)
        #expect(stops.count >= 4)
        #expect(Set(stops.map(\.id)).count == stops.count)
        #expect(Set(stops.map(\.title)).count == stops.count)
        #expect(stops.last?.waitingOn == .nobody && stops.last?.id == "done")
        #expect(stops.dropLast().allSatisfy { $0.waitingOn != .nobody && $0.kind != .end })
        #expect(stops.allSatisfy { !$0.about.isEmpty })
    }

    /// The ids of 2026-12-27. Records on phones have them, so none may go.
    @Test func noStopThatWasEverSavedIsGone() {
        let saved: [MatterCategory: String] = [
            .returnPreparation: "documents preparing questions review signature ready filed processing letter done",
            .examination: "letter gathering sent meeting proposed response deficiency assessed done",
            .appeals: "protest filed assigned conference considering offer decision done",
            .collection: "notice financials levy lien proposal submitted agreement done",
            .cdp: "notice request filed preparing held determination done",
            .penalties: "notice facts drafting sent denied done",
            .innocentSpouse: "facts drafting filed preliminary appeals final done",
            .employmentTax: "contact gathering interview review proposed protest assessed done",
            .informationReporting: "notice gathering drafting sent decision done",
            .taxCourt: "petition filed answer appeals preparation calendar submitted decision done",
            .other: "opened client working irs done",
        ]
        for category in MatterCategory.allCases {
            let ids = Set(Roadmap.stops(for: category).map(\.id))
            #expect(ids.isSuperset(of: (saved[category] ?? "?").split(separator: " ").map(String.init)))
        }
    }

    // MARK: Ways on

    @Test(arguments: MatterCategory.allCases)
    func everyWayLeadsToAStopAndEveryStopCanBeReached(_ category: MatterCategory) {
        let stops = Roadmap.stops(for: category)
        for stop in stops.dropLast() {
            let ways = Roadmap.ways(from: stop, in: category)
            #expect(!ways.isEmpty, "\(stop.id) is a dead end")
            #expect(Set(ways.map(\.label)).count == ways.count, "\(stop.id)")
            for way in ways {
                #expect(Roadmap.stop(way.stop, in: way.category) != nil, "\(stop.id) > \(way.category)/\(way.stop)")
                #expect(way.category != category || way.stop != stop.id, "\(stop.id) leads to itself")
            }
            #expect(!Roadmap.usualWay(from: stop, in: category).isEmpty)
        }
        #expect(Roadmap.ways(from: stops[stops.count - 1], in: category).isEmpty)
    }

    @Test func noStopIsAnIsland() {
        var reached = Set(MatterCategory.allCases.map { "\($0.rawValue)/\(Roadmap.stops(for: $0)[0].id)" })
        for category in MatterCategory.allCases {
            for stop in Roadmap.stops(for: category) {
                for way in Roadmap.ways(from: stop, in: category) { reached.insert("\(way.category.rawValue)/\(way.stop)") }
            }
        }
        let all = Set(MatterCategory.allCases.flatMap { kind in Roadmap.stops(for: kind).map { "\(kind.rawValue)/\($0.id)" } })
        #expect(all.subtracting(reached).sorted() == [])
    }

    @Test func aNoticeOfDeficiencyBranchesAsOnTheMap() throws {
        let stop = try #require(Roadmap.stop("deficiency", in: .examination))
        let ways = Roadmap.ways(from: stop, in: .examination)
        #expect(ways.contains { $0.category == .taxCourt && $0.stop == "petition" })
        #expect(ways.contains { $0.category == .examination && $0.stop == "assessed" })
    }

    // MARK: Finding a stop by its letter

    @Test(arguments: [
        ("LT11", "levy"), ("lt 11", "levy"), ("Letter 3172", "lien"), ("cp-504", "reminders"), ("CP 504B", "reminders"), ("cp14", "notice"),
    ])
    func aLetterNumberFindsTheStop(typed: String, stop: String) {
        #expect(Roadmap.find(typed).contains { $0.category == .collection && $0.stop.id == stop })
    }

    @Test func aNumberDoesNotFindOtherLetters() {
        #expect(!Roadmap.find("CP14").contains { $0.stop.letters.allSatisfy { !$0.contains("14") } })
        #expect(Roadmap.find("99999").isEmpty && Roadmap.find(" ").isEmpty)
        #expect(Roadmap.find("subordination").map(\.stop.id) == ["liensubordination"])
    }

    // MARK: A matter

    private func matter(_ category: MatterCategory, _ stop: String? = nil) throws -> Matter {
        try Matter(
            id: "m", taxpayerId: "t", category: category, matterType: "Audit", status: .open, taxYears: [2023],
            openedDate: "2027-01-05", roadmapStop: stop, isJoint: true)
    }

    @Test func aMatterWithoutAStopIsAtTheFirstOne() throws {
        #expect(Roadmap.current(of: try matter(.returnPreparation)).id == "documents")
    }

    /// Stops can be renamed or dropped in a later build; the matter must still open.
    @Test func anUnknownStopFallsBackToTheFirstOne() throws {
        #expect(Roadmap.current(of: try matter(.examination, "gone")) == Roadmap.stops(for: .examination)[0])
    }

    @Test func aMatterSavedBeforeRoadmapsStillDecodes() throws {
        let json = """
            {"id":"m","taxpayerId":"t","category":"examination","matterType":"Audit","status":"open",
             "taxYears":[2023],"openedDate":"2026-11-28"}
            """
        let matter = try JSONDecoder().decode(Matter.self, from: Data(json.utf8))
        #expect(matter.roadmapStop == nil && matter.roadmapPassed == nil)
    }

    @Test func whereItHasBeenIsKept() throws {
        var records = PracticeRecords(matters: [try matter(.examination)])
        func move(_ id: String) throws {
            records.move(
                matterId: "m", to: try #require(Roadmap.stop(id, in: .examination)), entryId: id, at: "2027-01-06T00:00:00Z")
        }
        try move("mail")
        try move("gathering")
        #expect(records.matter("m")?.roadmapPassed == ["letter", "mail"])
        try move("mail")
        #expect(records.matter("m")?.roadmapPassed == ["letter", "gathering"], "going back is no longer being past it")
    }

    @Test func itGoesOnInAnotherKindOfMatter() throws {
        var records = PracticeRecords(
            taxpayers: [try Taxpayer(id: "t", type: .individual, name: "Ada")], matters: [try matter(.examination, "deficiency")])
        let way = try #require(
            Roadmap.ways(from: Roadmap.current(of: records.matters[0]), in: .examination).first { $0.category == .taxCourt })
        try records.goOn(
            matterId: "m", way: way, newId: "n", closing: true, on: "2027-02-01", entryIds: ["a", "b", "c"],
            at: "2027-02-01T00:00:00Z")
        let next = try #require(records.matter("n"))
        #expect(next.category == .taxCourt && next.taxYears == [2023] && next.isJoint == true && next.taxCourtDetails != nil)
        #expect(Roadmap.current(of: next).id == "petition")
        #expect(records.matter("m")?.status == .closed)
        #expect(records.activity(matterId: "n").contains { $0.description == "Goes on from Audit, 2023" })
        #expect(records.activity(matterId: "m").contains { $0.description == "Goes on in Tax Court" })
    }
}
