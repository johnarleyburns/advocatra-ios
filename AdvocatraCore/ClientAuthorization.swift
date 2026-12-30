// SPDX-License-Identifier: AGPL-3.0-only
//
// How the IRS comes to talk with the practitioner about a client: a request that the client approves in their own IRS
// account, or a signed Form 2848 or 8821 (owner, 2026-12-30). The app sends neither.
//
// Read on 2026-12-30: irs.gov/taxproaccount, Publication 5533-B (Rev. 5-2026), irs.gov/account and
// irs.gov/tax-professionals/submit-forms-2848-and-8821-online.

public enum AuthorizationStatus: Sendable, Equatable {
    case missing
    /// Sent through Tax Pro Account, and not approved yet.
    case requested(String)
    case approved(String)
    case signedForm

    public var isDone: Bool {
        switch self {
        case .approved, .signedForm: true
        case .missing, .requested: false
        }
    }
}

public enum TaxProAccount {
    public static let form = "Tax Pro Account"
    public static let page = LawSource(label: "Tax Pro Account", title: "Sign in, get a CAF number, request authorization", url: "https://www.irs.gov/TaxProAccount")
    public static let clientPage = LawSource(label: "IRS online account", title: "Where the client approves", url: "https://www.irs.gov/account")
    public static let upload = LawSource(
        label: "Submit Forms 2848 and 8821 online", title: "Upload a signed form",
        url: "https://www.irs.gov/tax-professionals/submit-forms-2848-and-8821-online")

    public static func canRequest(for type: TaxpayerType) -> Bool { type == .individual }

    public static let cafSteps = [
        "Open Tax Pro Account and sign in, or create an account. The IRS checks who you are.",
        "Request an individual CAF number there. If you had one before, it is on a CAF letter from the IRS.",
        "Write the number below. It then goes on every Form 2848 and 8821.",
        "In your Tax Pro Account profile, see whether the number is linked. One that you got there may be already. If not, link it: the IRS mails a PIN, usually within one to two weeks.",
    ]

    public static let requestSteps = [
        "Ask the client which name and address the IRS has. They have to match, and it has to be a US address.",
        "In Tax Pro Account, request power of attorney with the client's name, address and number, the tax matters and the years.",
        "Tell the client to approve it in their IRS online account. A request that is not approved within 120 days goes away.",
    ]

    /// To send as a text or an email. No number and nothing about the case is in it.
    public static func clientMessage(practitioner: String) -> String {
        """
        Please let the IRS talk with \(practitioner) about your taxes:

        1. Go to https://www.irs.gov/account and sign in to your individual account, or create one. You need a photo ID.
        2. Open Authorizations.
        3. Read the request from \(practitioner), then approve and sign it.

        Please tell me when it is done. I will never ask for your IRS password or a sign-in code.
        """
    }
}

extension PracticeRecords {
    public func authorization(of clientId: String) -> AuthorizationStatus {
        if hasSigned(.authorization, taxpayerId: clientId) { return .signedForm }
        guard let online = taxpayer(clientId)?.representationAuthorization else { return .missing }
        if online.onFile { return online.signedDate.map(AuthorizationStatus.approved) ?? .signedForm }
        return online.requestedDate.map(AuthorizationStatus.requested) ?? .missing
    }

    public mutating func requestedOnline(_ clientId: String, on day: String) {
        setOnline(clientId, RepresentationAuthorization(onFile: false, form: TaxProAccount.form, requestedDate: day))
    }

    public mutating func approvedOnline(_ clientId: String, on day: String) {
        let requested = taxpayer(clientId)?.representationAuthorization?.requestedDate
        setOnline(clientId, RepresentationAuthorization(onFile: true, form: TaxProAccount.form, signedDate: day, requestedDate: requested))
    }

    /// Withdrawn, or written down by mistake.
    public mutating func clearOnline(_ clientId: String) { setOnline(clientId, nil) }

    private mutating func setOnline(_ clientId: String, _ value: RepresentationAuthorization?) {
        guard var client = taxpayer(clientId) else { return }
        client.representationAuthorization = value
        save(client)
    }
}

/// Something the practice needs once. Whoever does not want it dismisses it, and it stays away.
public enum SetupReminder: String, Sendable, CaseIterable, Identifiable {
    case cafNumber = "caf-number"

    public var id: String { rawValue }
    public var title: String { "Get your CAF number" }
    public var about: String { "The IRS number of a representative. You need it to request authorization from a client online." }

    public static func due(_ practice: PracticeProfile) -> [SetupReminder] {
        allCases.filter { reminder in
            guard practice.dismissedReminders?.contains(reminder.rawValue) != true else { return false }
            return switch reminder {
            case .cafNumber: practice.cafNumber.isBlankText
            }
        }
    }
}

extension PracticeProfile {
    public mutating func dismiss(_ reminder: SetupReminder) {
        dismissedReminders = (dismissedReminders ?? []).filter { $0 != reminder.rawValue } + [reminder.rawValue]
    }
}
