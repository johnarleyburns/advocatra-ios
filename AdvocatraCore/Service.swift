// SPDX-License-Identifier: AGPL-3.0-only

public enum ServicePricing: String, Codable, Sendable, CaseIterable {
    case flat
    case hourly
}

/// One entry of the practice's service catalog.
public struct Service: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var pricing: ServicePricing
    /// For the whole service, or for an hour of it.
    public var amountCents: Int

    public init(id: String, name: String, pricing: ServicePricing, amountCents: Int) {
        self.id = id
        self.name = name
        self.pricing = pricing
        self.amountCents = amountCents
    }

    public var priceText: String { Cents.text(amountCents) + (pricing == .hourly ? " per hour" : "") }
}

/// Circular 230, 31 CFR 10.30(b)(2): a practitioner may charge no more than the
/// published rates for at least 30 calendar days after the last date on which
/// the schedule of fees was published. Charging less, or nothing, is allowed.
public enum PublishedFees {
    public static let days = 30

    public static func mayRise(lastPublished: String?, today: String) -> Bool {
        guard let lastPublished, let passed = CaseDay.days(from: lastPublished, to: today) else { return true }
        return passed > days
    }
}
