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
        #expect(stops.last?.waitingOn == .nobody)
        #expect(stops.dropLast().allSatisfy { $0.waitingOn != .nobody })
    }

    @Test func aMatterWithoutAStopIsAtTheFirstOne() throws {
        let matter = try Matter(
            id: "m", taxpayerId: "t", category: .returnPreparation, matterType: "Form 1040", status: .open,
            openedDate: "2027-01-05")
        #expect(Roadmap.current(of: matter).id == Roadmap.stops(for: .returnPreparation)[0].id)
    }

    /// Stops can be renamed or dropped in a later build; the matter must still open.
    @Test func anUnknownStopFallsBackToTheFirstOne() throws {
        var matter = try Matter(
            id: "m", taxpayerId: "t", category: .examination, matterType: "Audit", status: .open,
            openedDate: "2027-01-05")
        matter.roadmapStop = "gone"
        #expect(Roadmap.current(of: matter) == Roadmap.stops(for: .examination)[0])
    }

    @Test func aMatterSavedBeforeRoadmapsStillDecodes() throws {
        let json = """
            {"id":"m","taxpayerId":"t","category":"examination","matterType":"Audit","status":"open",
             "taxYears":[2023],"openedDate":"2026-11-28"}
            """
        let matter = try JSONDecoder().decode(Matter.self, from: Data(json.utf8))
        #expect(matter.roadmapStop == nil)
    }
}
