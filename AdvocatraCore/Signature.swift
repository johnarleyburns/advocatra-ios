// SPDX-License-Identifier: AGPL-3.0-only

public struct SignaturePoint: Sendable, Equatable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// A place on a form in PDF points, measured from the bottom left.
public struct FormBox: Sendable, Equatable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

/// Ink, as lines. Both axes use the width of the pad as their unit, and y grows
/// downward as on a screen. It exists only while a document is being made: the
/// vault keeps the signed PDF, never a signature that could be used again.
public struct Signature: Sendable, Equatable {
    public var strokes: [[SignaturePoint]]

    public init(strokes: [[SignaturePoint]]) { self.strokes = strokes }

    public var isBlank: Bool {
        let points = strokes.flatMap(\.self)
        guard let left = points.map(\.x).min(), let right = points.map(\.x).max() else { return true }
        return right - left < 0.05
    }

    /// The ink as large as the box allows, in its own proportions, at the left.
    public func strokes(fitting box: FormBox) -> [[SignaturePoint]] {
        let points = strokes.flatMap(\.self)
        guard let left = points.map(\.x).min(), let right = points.map(\.x).max(),
            let top = points.map(\.y).min(), let bottom = points.map(\.y).max()
        else { return [] }
        let scale = min(box.width / max(right - left, 0.001), box.height / max(bottom - top, 0.001))
        return strokes.map { stroke in
            stroke.map {
                SignaturePoint(x: box.x + ($0.x - left) * scale, y: box.y + (bottom - $0.y) * scale)
            }
        }
    }
}

public struct SignedMark: Sendable, Equatable {
    public var signature: Signature
    public var day: String

    public init(signature: Signature, day: String) {
        self.signature = signature
        self.day = day
    }
}
