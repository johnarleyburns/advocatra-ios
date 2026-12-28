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
    /// Something written down for the file. Nobody was on the other side.
    case note

    public var name: String {
        switch self {
        case .phone: "Call"
        case .mail: "Letter"
        case .fax: "Fax"
        case .efax: "Online fax"
        case .email: "Email"
        case .portal: "Website or portal"
        case .inPerson: "Meeting"
        case .note: "Note"
        }
    }

    public var hasDirection: Bool { self != .inPerson && self != .note }
}

public enum ContactRole: String, Codable, Sendable, CaseIterable {
    case client
    case irs
    case other

    public var title: String {
        switch self {
        case .client: "Client"
        case .irs: "IRS"
        case .other: "Someone else"
        }
    }
}

/// What the practitioner asked, and what was answered.
public struct AskedQuestion: Codable, Sendable, Equatable {
    public var question: String
    public var answer: String

    public init(question: String, answer: String) {
        self.question = question
        self.answer = answer
    }
}

public struct Correspondence: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    /// Nil for what is about the client as a whole. Then `taxpayerId` says whose it is.
    public var matterId: String?
    public var direction: CorrespondenceDirection
    public var method: CorrespondenceMethod
    public var date: String
    public var summary: String
    public var relatedDocumentIds: [String]
    /// Who was on the other side, such as an IRS employee and their ID number.
    public var party: String?
    public var taxpayerId: String?
    /// `HH:mm` where the practitioner was. Optional like everything after it, so older records open.
    public var time: String?
    public var role: ContactRole?
    public var questions: [AskedQuestion]?
    /// Never in anything made for an outsider, such as advice that may be privileged (26 U.S.C. 7525).
    public var isPrivate: Bool?
    /// When it was written down, which is worth as much as what it says.
    public var recordedAt: String?
    public var changedAt: String?

    public var isKeptPrivate: Bool { isPrivate == true }
    public var asked: [AskedQuestion] { questions ?? [] }

    public var title: String {
        let inbound = direction == .inbound
        return switch method {
        case .phone: inbound ? "Call received" : "Call made"
        case .portal: inbound ? "Received online" : "Sent online"
        case .inPerson, .note: method.name
        default: "\(method.name) \(inbound ? "received" : "sent")"
        }
    }

    public init(
        id: String,
        matterId: String?,
        direction: CorrespondenceDirection,
        method: CorrespondenceMethod,
        date: String,
        summary: String,
        relatedDocumentIds: [String] = [],
        party: String? = nil,
        taxpayerId: String? = nil,
        time: String? = nil,
        role: ContactRole? = nil,
        questions: [AskedQuestion] = [],
        isPrivate: Bool = false,
        recordedAt: String? = nil,
        changedAt: String? = nil
    ) throws {
        guard !summary.isEmpty else {
            throw CaseValidationError.invalidField("summary", "must not be empty")
        }
        guard matterId != nil || taxpayerId != nil else {
            throw CaseValidationError.invalidField("taxpayerId", "a record belongs to a matter or a client")
        }
        self.id = id
        self.matterId = matterId
        self.direction = direction
        self.method = method
        self.date = date
        self.summary = summary
        self.relatedDocumentIds = relatedDocumentIds
        self.party = party
        self.taxpayerId = taxpayerId
        self.time = time
        self.role = role
        self.questions = questions.isEmpty ? nil : questions
        self.isPrivate = isPrivate ? true : nil
        self.recordedAt = recordedAt
        self.changedAt = changedAt
    }
}
