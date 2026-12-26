// SPDX-License-Identifier: AGPL-3.0-only

public enum EngagementPricingType: String, Codable, Sendable {
    case flat
    case hourly
    case retainer
    case proBono = "pro-bono"
}

public enum EngagementStatus: String, Codable, Sendable {
    case proposed
    case accepted
    case active
    case completed
    case cancelled
}

/// What was agreed with a client about one piece of work, and what it costs.
public struct Engagement: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var taxpayerId: String
    public var matterId: String?
    public var taxYear: Int?
    public var description: String
    /// What is included, copied from the catalog, so a later change there cannot change what was agreed.
    public var services: [String]
    public var pricingType: EngagementPricingType
    /// Integer cents. Required when `pricingType == .flat`.
    public var committedAmountCents: Int?
    /// Integer cents per hour. Required when `pricingType == .hourly`.
    public var hourlyRateCentsPerHour: Int?
    public var status: EngagementStatus
    public var createdAt: String
    public var acceptedAt: String?

    public init(
        id: String,
        taxpayerId: String,
        matterId: String? = nil,
        taxYear: Int? = nil,
        description: String,
        services: [String] = [],
        pricingType: EngagementPricingType,
        committedAmountCents: Int? = nil,
        hourlyRateCentsPerHour: Int? = nil,
        status: EngagementStatus,
        createdAt: String,
        acceptedAt: String? = nil
    ) throws {
        guard !description.isEmpty else {
            throw CaseValidationError.invalidField("description", "must not be empty")
        }
        if pricingType == .flat && committedAmountCents == nil {
            throw CaseValidationError.invalidField(
                "committedAmountCents", "required when pricingType is \"flat\"")
        }
        if pricingType == .hourly && hourlyRateCentsPerHour == nil {
            throw CaseValidationError.invalidField(
                "hourlyRateCentsPerHour", "required when pricingType is \"hourly\"")
        }
        self.id = id
        self.taxpayerId = taxpayerId
        self.matterId = matterId
        self.taxYear = taxYear
        self.description = description
        self.services = services
        self.pricingType = pricingType
        self.committedAmountCents = committedAmountCents
        self.hourlyRateCentsPerHour = hourlyRateCentsPerHour
        self.status = status
        self.createdAt = createdAt
        self.acceptedAt = acceptedAt
    }
}

extension Engagement {
    /// How the engagement letter puts it.
    public var feeText: String {
        let included = services.isEmpty ? description : services.joined(separator: ", ")
        switch pricingType {
        case .flat: return "A fixed fee of \(Cents.text(committedAmountCents ?? 0)) for: \(included)."
        case .hourly: return "\(Cents.text(hourlyRateCentsPerHour ?? 0)) per hour, for: \(included)."
        case .proBono: return "I do this work pro bono. You owe no fee."
        case .retainer: return ""
        }
    }
}
