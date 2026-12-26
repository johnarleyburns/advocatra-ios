// SPDX-License-Identifier: AGPL-3.0-only

/// A nine-digit taxpayer number that knows which kind it is, because IRS forms
/// have a separate box for each.
public struct TaxIdentifier: Sendable, Equatable {
    public enum Kind: String, Sendable {
        case ssn = "SSN"
        case itin = "ITIN"
        case ein = "EIN"
    }

    public let kind: Kind
    public let digits: String

    /// Nil unless there are exactly nine digits. Spaces and dashes are ignored.
    public init?(_ text: String, for type: TaxpayerType) {
        let kept = text.filter { !$0.isWhitespace && $0 != "-" }
        guard kept.count == 9, kept.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        digits = kept
        switch type {
        case .business: kind = .ein
        // An ITIN always begins with 9, and no SSN does (IRS, "Individual taxpayer
        // identification number"; SSA, "Social Security number randomization").
        case .individual: kind = kept.hasPrefix("9") ? .itin : .ssn
        }
    }

    public var formatted: String {
        kind == .ein
            ? "\(digits.prefix(2))-\(digits.suffix(7))"
            : "\(digits.prefix(3))-\(digits.dropFirst(3).prefix(2))-\(digits.suffix(4))"
    }

    public var masked: String {
        kind == .ein ? "••-•••\(digits.suffix(4))" : "•••-••-\(digits.suffix(4))"
    }
}
