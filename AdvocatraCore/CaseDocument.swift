// SPDX-License-Identifier: AGPL-3.0-only

/// Named `CaseDocument`, not
/// `Document`, to avoid any ambiguity with platform document types.
public enum CaseDocumentType: String, Codable, Sendable, CaseIterable {
    case identification
    case engagementLetter = "engagement-letter"
    case authorization
    case form
    case incomeRecord = "income-record"
    case taxReturn = "tax-return"
    case notice
    case correspondence
    case pleading
    case discovery
    case order
    case financial
    case other
}

extension CaseDocumentType {
    public var title: String {
        switch self {
        case .identification: "Identification"
        case .engagementLetter: "Engagement letter"
        case .authorization: "Form 2848 or 8821"
        case .form: "Other tax form"
        case .incomeRecord: "W-2, 1099 or other income record"
        case .taxReturn: "Tax return"
        case .notice: "IRS notice or letter"
        case .correspondence: "Correspondence"
        case .pleading: "Pleading"
        case .discovery: "Discovery"
        case .order: "Order"
        case .financial: "Financial record"
        case .other: "Other"
        }
    }
}

public struct CaseDocument: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var taxpayerId: String
    /// Nil for what belongs to the client as a whole, such as an ID.
    public var matterId: String?
    public var type: CaseDocumentType
    public var taxYear: Int?
    public var description: String
    /// The SHA-256 of the PDF, which is also the name of its file.
    public var fileRef: String
    public var uploadedAt: String
    /// Never suggested for an outsider.
    public var isPrivate: Bool?
    /// The day on which it went to somebody to sign. Nil when nobody has to sign it any more.
    public var awaitingSignatureSince: String?

    public var isKeptPrivate: Bool { isPrivate == true }

    public init(
        id: String,
        taxpayerId: String,
        matterId: String? = nil,
        type: CaseDocumentType,
        taxYear: Int? = nil,
        description: String,
        fileRef: String,
        uploadedAt: String,
        isPrivate: Bool? = nil,
        awaitingSignatureSince: String? = nil
    ) {
        self.id = id
        self.taxpayerId = taxpayerId
        self.matterId = matterId
        self.type = type
        self.taxYear = taxYear
        self.description = description
        self.fileRef = fileRef
        self.uploadedAt = uploadedAt
        self.isPrivate = isPrivate
        self.awaitingSignatureSince = awaitingSignatureSince
    }
}
