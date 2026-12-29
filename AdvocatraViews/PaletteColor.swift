// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Shades {
    /// Follows light and dark, and Increase Contrast.
    public var color: Color {
        #if canImport(UIKit)
        Color(
            uiColor: UIColor { traits in
                let shade = shade(isDark: traits.userInterfaceStyle == .dark, isStrong: traits.accessibilityContrast == .high)
                return UIColor(red: shade.red, green: shade.green, blue: shade.blue, alpha: 1)
            })
        #else
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let names: [NSAppearance.Name] = [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua]
                let match = appearance.bestMatch(from: names) ?? .aqua
                let shade = shade(
                    isDark: match == .darkAqua || match == .accessibilityHighContrastDarkAqua,
                    isStrong: match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua)
                return NSColor(srgbRed: shade.red, green: shade.green, blue: shade.blue, alpha: 1)
            })
        #endif
    }

    private func shade(isDark: Bool, isStrong: Bool) -> RGB {
        isStrong ? (isDark ? darkHighContrast : lightHighContrast) : (isDark ? dark : light)
    }
}

extension Color {
    public static let good = Palette.good.shades.color
    public static let attention = Palette.attention.shades.color
    public static let problem = Palette.problem.shades.color
    public static let onFill = Palette.onFill.color
    public static let quiet = Palette.quiet.color
}

extension RoadmapLine {
    public var color: Color { palette.shades.color }
}
