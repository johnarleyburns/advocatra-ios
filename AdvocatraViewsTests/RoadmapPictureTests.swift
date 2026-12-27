// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import ImageIO
import SwiftUI
import Testing
import UniformTypeIdentifiers

@testable import AdvocatraViews

/// Draws the map with invented clients. CI prints the pictures, so that a
/// person can look at them.
@MainActor
@Suite struct RoadmapPictureTests {
    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        let people: [(String, MatterCategory, String, String?, [Int])] = [
            ("Ada Example", .returnPreparation, "Form 1040", "documents", [2026]),
            ("Bo Sample", .returnPreparation, "Form 1040", "documents", [2026]),
            ("Cy Placeholder", .returnPreparation, "Form 1040 with Schedule C", "review", [2025, 2026]),
            ("Example Holdings LLC", .returnPreparation, "Form 1120-S", "processing", [2025]),
            ("Dee Testcase", .examination, "Office audit", "sent", [2023]),
            ("A Very Long Example Company Name of Texas, Incorporated", .examination, "Field audit", "proposed", [2021, 2022, 2023]),
            ("Ada Example", .cdp, "Lien hearing", "filed", [2020]),
            ("Fay Mockup", .collection, "Installment agreement", "financials", [2019, 2022]),
        ]
        for (index, person) in people.enumerated() {
            let id = records.taxpayers.first { $0.name == person.0 }?.id ?? "t\(index)"
            records.save(try Taxpayer(id: id, type: .individual, name: person.0))
            records.save(
                try Matter(
                    id: "m\(index)", taxpayerId: id, category: person.1, matterType: person.2, status: .open,
                    taxYears: person.4, openedDate: "2027-01-05", roadmapStop: person.3))
        }
        records.save(try CaseTask(id: "a", matterId: "m5", title: "Reply", dueDate: "2027-01-02", status: .open))
        records.save(try CaseTask(id: "b", matterId: "m4", title: "Reply", dueDate: "2027-02-01", status: .open))
        return records
    }

    private func draw(_ view: some View, _ name: String, width: CGFloat = 393, dark: Bool = false) throws {
        let page = view.padding(16).frame(width: width).background(dark ? Color.black : Color.white)
            .environment(\.colorScheme, dark ? .dark : .light)
        let renderer = ImageRenderer(content: page)
        renderer.scale = 1.5
        let image = try #require(renderer.cgImage)
        #expect(image.width > 500 && image.height > 40)
        guard let folder = ProcessInfo.processInfo.environment["ADVOCATRA_SAMPLES"] else { return }
        let url = URL(fileURLWithPath: folder).appendingPathComponent(name + ".png")
        let file = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(file, image, nil)
        #expect(CGImageDestinationFinalize(file))
    }

    @Test(arguments: [false, true])
    func everyone(dark: Bool) throws {
        let board = try records().roadmapBoard()
        try draw(
            VStack(spacing: 24) {
                RoadmapOverview(board: board)
                RoadmapMap(board: board, today: "2027-01-10") { _, label in label }
            }, dark ? "Map everyone dark" : "Map everyone", dark: dark)
    }

    @Test func everyoneOnAWideScreen() throws {
        let board = try records().roadmapBoard()
        try draw(RoadmapMap(board: board, today: "2027-01-10", columns: 3) { _, label in label }, "Map wide", width: 1000)
    }

    @Test func everyStopOfCollection() throws {
        let records = try records()
        try draw(
            RoadmapMap(
                board: records.roadmapJourney(matterId: "m7", everyStop: true), today: "2027-01-10", isOneMatter: true,
                detail: .ways
            ) { _, label in label }, "Map every stop")
    }

    @Test func oneClient() throws {
        let records = try records()
        try draw(
            VStack(alignment: .leading, spacing: 24) {
                ForEach(records.matters(taxpayerId: "t0")) { matter in
                    Text(matter.heading).font(.title3.bold())
                    MatterTrack(matter: matter)
                    RoadmapMap(
                        board: records.roadmapJourney(matterId: matter.id), today: "2027-01-10", isOneMatter: true
                    ) { _, label in label }
                }
            }, "Map one client")
    }
}
