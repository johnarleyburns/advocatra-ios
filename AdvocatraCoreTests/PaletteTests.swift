// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

/// Apple's guidelines ask for 4.5:1 for text up to 17 points, and 3:1 for symbols and lines.
@Suite struct PaletteTests {
    /// The grounds that iOS puts under text: plain, grouped, and raised in the dark.
    private let light = [RGB(0xFFFFFF), RGB(0xF2F2F7)]
    private let dark = [RGB(0x000000), RGB(0x1C1C1E), RGB(0x2C2C2E)]

    private func worst(_ color: RGB, on grounds: [RGB]) -> Double { grounds.map { color.contrast(with: $0) }.min()! }

    @Test func contrastIsMeasuredAsInWCAG() {
        #expect(abs(RGB(0x000000).contrast(with: RGB(0xFFFFFF)) - 21) < 0.01)
        #expect(abs(RGB(0x777777).contrast(with: RGB(0xFFFFFF)) - 4.48) < 0.01)
    }

    @Test(arguments: Palette.allCases) func everyColorReadsAsSmallText(_ palette: Palette) {
        let shades = palette.shades
        #expect(worst(shades.light, on: light) >= 4.5)
        #expect(worst(shades.dark, on: dark) >= 4.5)
    }

    @Test(arguments: Palette.allCases) func increaseContrastRaisesIt(_ palette: Palette) {
        let shades = palette.shades
        #expect(worst(shades.lightHighContrast, on: light) >= 7)
        #expect(worst(shades.darkHighContrast, on: dark) >= 7)
    }

    /// The words on a filled button or a line's name.
    @Test(arguments: Palette.allCases) func wordsOnAFillRead(_ palette: Palette) {
        let shades = palette.shades
        let words = Palette.onFill
        #expect(shades.light.contrast(with: words.light) >= 4.5)
        #expect(shades.dark.contrast(with: words.dark) >= 4.5)
        #expect(shades.lightHighContrast.contrast(with: words.lightHighContrast) >= 7)
        #expect(shades.darkHighContrast.contrast(with: words.darkHighContrast) >= 7)
    }

    /// A client at a stop stands on a faint tint of the line, and "Overdue" is written there.
    @Test(arguments: RoadmapLine.allCases) func overdueReadsOnTheTintOfEveryLine(_ line: RoadmapLine) {
        let shades = line.palette.shades
        let problem = Palette.problem.shades
        for ground in light { #expect(problem.light.contrast(with: shades.light.mixed(into: ground, Palette.tint)) >= 4.5) }
        for ground in dark { #expect(problem.dark.contrast(with: shades.dark.mixed(into: ground, Palette.tint)) >= 4.5) }
    }

    /// The system's gray for less important words is 3.4:1 on a grouped page, so those words have a gray of ours.
    @Test func quietWordsReadOnEveryGround() {
        let quiet = Palette.quiet
        #expect(worst(quiet.light, on: light) >= 4.5)
        #expect(worst(quiet.dark, on: dark) >= 4.5)
        #expect(worst(quiet.lightHighContrast, on: light) >= 7)
        #expect(worst(quiet.darkHighContrast, on: dark) >= 7)
        for line in RoadmapLine.allCases.map(\.palette.shades) {
            for ground in light { #expect(quiet.light.contrast(with: line.light.mixed(into: ground, Palette.tint)) >= 4.5) }
            for ground in dark { #expect(quiet.dark.contrast(with: line.dark.mixed(into: ground, Palette.tint)) >= 4.5) }
        }
    }

    /// What can be tapped has a color that means nothing else.
    @Test func theAccentIsNoLine() {
        #expect(!RoadmapLine.allCases.map(\.palette).contains(.accent))
    }

    /// Xcode takes the accent from the asset catalog, so the two have to agree.
    @Test func theAssetIsTheAccent() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Advocatra/Resources/Assets.xcassets/AccentColor.colorset/Contents.json")
        let json = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
        let found = try #require(json["colors"] as? [[String: Any]]).map { entry -> String in
            let parts = (entry["color"] as? [String: Any])?["components"] as? [String: String]
            return ["red", "green", "blue"].map { (parts?[$0] ?? "").replacingOccurrences(of: "0x", with: "") }.joined()
        }
        let shades = Palette.accent.shades
        #expect(found == [shades.light, shades.dark, shades.lightHighContrast, shades.darkHighContrast].map(\.hex))
    }
}
