// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

public struct RGB: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(_ hex: UInt32) {
        red = Double(hex >> 16 & 0xFF) / 255
        green = Double(hex >> 8 & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    private init(red: Double, green: Double, blue: Double) { (self.red, self.green, self.blue) = (red, green, blue) }

    public var hex: String {
        [red, green, blue].map { part in
            let digits = String(Int((part * 255).rounded()), radix: 16, uppercase: true)
            return digits.count == 1 ? "0" + digits : digits
        }.joined()
    }

    /// https://www.w3.org/TR/WCAG22/#dfn-relative-luminance
    public var luminance: Double {
        func linear(_ part: Double) -> Double { part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// https://www.w3.org/TR/WCAG22/#dfn-contrast-ratio
    public func contrast(with other: RGB) -> Double {
        (max(luminance, other.luminance) + 0.05) / (min(luminance, other.luminance) + 0.05)
    }

    public func mixed(into ground: RGB, _ share: Double) -> RGB {
        RGB(
            red: red * share + ground.red * (1 - share), green: green * share + ground.green * (1 - share),
            blue: blue * share + ground.blue * (1 - share))
    }
}

public struct Shades: Equatable, Sendable {
    public let light: RGB
    public let dark: RGB
    public let lightHighContrast: RGB
    public let darkHighContrast: RGB

    init(_ light: UInt32, _ dark: UInt32, _ lightHighContrast: UInt32, _ darkHighContrast: UInt32) {
        (self.light, self.dark) = (RGB(light), RGB(dark))
        (self.lightHighContrast, self.darkHighContrast) = (RGB(lightHighContrast), RGB(darkHighContrast))
    }
}

/// The colors that are ours. Everything else is the system's: labels, grounds, separators.
///
/// The system's orange and green are too light for small words on white (2.2:1), and its red is close. These keep their
/// meaning and are dark enough, or light enough in the dark. Each has a stronger one for Increase Contrast.
public enum Palette: String, CaseIterable, Sendable {
    /// What can be tapped: the pale blue light of actinium in the dark, and its depth in the light.
    case accent
    case good, attention, problem
    /// The lines of the roadmap.
    case preparation, processing, exam, appeals, litigation, collection, other, done

    public var shades: Shades {
        switch self {
        case .accent: Shades(0x0A5F9E, 0x8CCBFF, 0x073E69, 0xBDE2FF)
        case .good, .collection: Shades(0x1B7A35, 0x4AD968, 0x0E5322, 0x8BEBA0)
        case .attention, .exam: Shades(0xA34A00, 0xFFA654, 0x6E3200, 0xFFC890)
        case .problem, .litigation: Shades(0xB71C26, 0xFF9A9C, 0x8A0F18, 0xFFBEC0)
        case .preparation: Shades(0x4A44C4, 0xB4B6FF, 0x322D94, 0xCFD0FF)
        case .processing: Shades(0x006C7B, 0x45D5E3, 0x004D58, 0x9BEAF2)
        case .appeals: Shades(0x8E24A8, 0xE79BFF, 0x661480, 0xF0C2FF)
        case .other: Shades(0x7A5233, 0xDDB08C, 0x563720, 0xEBCDB4)
        case .done: Shades(0x5C5C61, 0xAEAEB2, 0x3F3F43, 0xD0D0D5)
        }
    }

    /// Words on a fill of any of these.
    public static let onFill = Shades(0xFFFFFF, 0x04121F, 0xFFFFFF, 0x000000)
    /// Words that matter less, such as a date under a title. The same gray as a matter that is done.
    public static let quiet = Palette.done.shades
    /// How strong the ground of a line's color is under a client.
    public static let tint = 0.13
}

extension RoadmapLine {
    public var palette: Palette {
        switch self {
        case .preparation: .preparation
        case .processing: .processing
        case .exam: .exam
        case .appeals: .appeals
        case .litigation: .litigation
        case .collection: .collection
        case .other: .other
        case .done: .done
        }
    }
}
