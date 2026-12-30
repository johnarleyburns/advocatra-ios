// SPDX-License-Identifier: AGPL-3.0-only

public enum TaxpayerType: String, Codable, Sendable, CaseIterable {
    case individual
    case business
}

public struct RepresentationAuthorization: Codable, Sendable, Equatable {
    public var onFile: Bool
    public var form: String?
    public var signedDate: String?
    /// The day of a request in Tax Pro Account that the client has to approve.
    public var requestedDate: String?

    public init(onFile: Bool, form: String? = nil, signedDate: String? = nil, requestedDate: String? = nil) {
        self.onFile = onFile
        self.form = form
        self.signedDate = signedDate
        self.requestedDate = requestedDate
    }
}

/// The other spouse, as far as forms ask. A spouse whom the practitioner
/// represents is a client too, with a Form 2848 of their own.
public struct Spouse: Codable, Sendable, Equatable {
    public var name: String
    public var taxpayerIdNumber: String?
    public var birthDate: String?
    public var phone: String?

    public init(name: String, taxpayerIdNumber: String? = nil, birthDate: String? = nil, phone: String? = nil) {
        self.name = name
        self.taxpayerIdNumber = taxpayerIdNumber
        self.birthDate = birthDate
        self.phone = phone
    }
}

public struct Taxpayer: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var type: TaxpayerType
    public var name: String
    /// SSN or EIN. Part of the encrypted record; never surfaced in an index, log or manifest.
    public var taxpayerIdNumber: String?
    /// An individual may have an EIN as well, for a sole proprietorship or
    /// household employees. Forms 2848 and 8821 have room for both.
    public var employerIdNumber: String?
    public var address: String?
    public var phones: [String]
    public var emails: [String]
    public var representationAuthorization: RepresentationAuthorization?
    public var notes: String?
    /// Of a person only.
    public var birthDate: String?
    public var spouse: Spouse?
    /// Of the `ClientSource` that sent them.
    public var sourceId: String?
    /// An invented client to practice on. Read it through `isStudy`.
    public var study: Bool?
    /// Opens every secure message to this client. The client has it too.
    public var secureMailPassword: String?

    public var isStudy: Bool { study == true }

    public init(
        id: String,
        type: TaxpayerType,
        name: String,
        taxpayerIdNumber: String? = nil,
        employerIdNumber: String? = nil,
        address: String? = nil,
        phones: [String] = [],
        emails: [String] = [],
        representationAuthorization: RepresentationAuthorization? = nil,
        notes: String? = nil,
        birthDate: String? = nil,
        spouse: Spouse? = nil,
        sourceId: String? = nil,
        study: Bool? = nil,
        secureMailPassword: String? = nil
    ) throws {
        guard !name.isEmpty else {
            throw CaseValidationError.invalidField("name", "must not be empty")
        }
        self.id = id
        self.type = type
        self.name = name
        self.taxpayerIdNumber = taxpayerIdNumber
        self.employerIdNumber = employerIdNumber
        self.address = address
        self.phones = phones
        self.emails = emails
        self.representationAuthorization = representationAuthorization
        self.notes = notes
        self.birthDate = birthDate
        self.spouse = spouse
        self.sourceId = sourceId
        self.study = study
        self.secureMailPassword = secureMailPassword
    }
}

public enum CaseValidationError: Error, Equatable, CustomStringConvertible {
    case invalidField(String, String)

    public var description: String {
        switch self {
        case let .invalidField(field, reason):
            return "\(field): \(reason)"
        }
    }
}
