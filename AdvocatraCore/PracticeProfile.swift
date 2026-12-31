// SPDX-License-Identifier: AGPL-3.0-only

/// The letters of Form 2848, Part II, that a tax practice uses.
public enum Designation: String, Codable, Sendable, CaseIterable {
    case attorney = "a"
    case certifiedPublicAccountant = "b"
    case enrolledAgent = "c"

    public var title: String {
        switch self {
        case .attorney: "Attorney"
        case .certifiedPublicAccountant: "Certified public accountant"
        case .enrolledAgent: "Enrolled agent"
        }
    }
}

/// The practitioner, as letters and IRS forms name them.
public struct PracticeProfile: Codable, Sendable, Equatable {
    public var name: String
    public var firmName: String
    public var address: String
    public var phone: String
    public var fax: String
    public var email: String
    public var cafNumber: String
    public var ptin: String
    public var designation: Designation
    /// The state, as two letters. Not used for an enrolled agent.
    public var jurisdiction: String
    /// Bar, licence or enrolment card number.
    public var licenseNumber: String
    /// The owner's own engagement letter. Nil means the starter text.
    public var letterTemplate: String?
    /// Where clients send Zelle payments: a tag, email address or phone number.
    /// Optional like everything added after the first build, so older records open.
    public var zelle: String?
    /// Anything else an invoice should say about paying.
    public var paymentNote: String?
    /// Whether the phone reminds the owner of deadlines. Nil is off.
    public var remindersOn: Bool?
    /// Opens the app without asking for a face, finger or passcode. Nil is off: it asks.
    public var appLockOff: Bool?
    /// `SetupReminder`s that the owner does not want to see again.
    public var dismissedReminders: [String]?
    /// His own, to sign with one tap. It goes on a paper only when he taps to sign that one.
    public var signature: Signature?

    public static let empty = PracticeProfile(
        name: "", firmName: "", address: "", phone: "", fax: "", email: "", cafNumber: "", ptin: "",
        designation: .enrolledAgent, jurisdiction: "", licenseNumber: "")

    public init(
        name: String, firmName: String, address: String, phone: String, fax: String, email: String,
        cafNumber: String, ptin: String, designation: Designation, jurisdiction: String, licenseNumber: String,
        letterTemplate: String? = nil, zelle: String? = nil, paymentNote: String? = nil, remindersOn: Bool? = nil,
        appLockOff: Bool? = nil, dismissedReminders: [String]? = nil, signature: Signature? = nil
    ) {
        self.name = name
        self.firmName = firmName
        self.address = address
        self.phone = phone
        self.fax = fax
        self.email = email
        self.cafNumber = cafNumber
        self.ptin = ptin
        self.designation = designation
        self.jurisdiction = jurisdiction
        self.licenseNumber = licenseNumber
        self.letterTemplate = letterTemplate
        self.zelle = zelle
        self.paymentNote = paymentNote
        self.remindersOn = remindersOn
        self.appLockOff = appLockOff
        self.dismissedReminders = dismissedReminders
        self.signature = signature
    }
}
