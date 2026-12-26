// SPDX-License-Identifier: AGPL-3.0-only

public enum CorrespondenceDirection: String, Codable, Sendable {
    case inbound
    case outbound
}

public enum CorrespondenceMethod: String, Codable, Sendable, CaseIterable {
    case phone
    case mail
    case fax
    case efax
    case email
    case portal
    case inPerson

    public var name: String {
        switch self {
        case .phone: "Call"
        case .mail: "Letter"
        case .fax: "Fax"
        case .efax: "Online fax"
        case .email: "Email"
        case .portal: "Website or portal"
        case .inPerson: "Meeting"
        }
    }
}

public struct Correspondence: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var matterId: String
    public var direction: CorrespondenceDirection
    public var method: CorrespondenceMethod
    public var date: String
    public var summary: String
    public var relatedDocumentIds: [String]
    /// Who was on the other side, such as an IRS employee and their ID number.
    public var party: String?

    public var title: String {
        let inbound = direction == .inbound
        return switch method {
        case .phone: inbound ? "Call received" : "Call made"
        case .portal: inbound ? "Received online" : "Sent online"
        case .inPerson: "Meeting"
        default: "\(method.name) \(inbound ? "received" : "sent")"
        }
    }

    public init(
        id: String,
        matterId: String,
        direction: CorrespondenceDirection,
        method: CorrespondenceMethod,
        date: String,
        summary: String,
        relatedDocumentIds: [String] = [],
        party: String? = nil
    ) throws {
        guard !summary.isEmpty else {
            throw CaseValidationError.invalidField("summary", "must not be empty")
        }
        self.id = id
        self.matterId = matterId
        self.direction = direction
        self.method = method
        self.date = date
        self.summary = summary
        self.relatedDocumentIds = relatedDocumentIds
        self.party = party
    }
}
