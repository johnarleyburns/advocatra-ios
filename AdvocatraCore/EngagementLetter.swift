// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// The practitioner's own letter with this client's facts put in.
public struct EngagementLetter: Sendable, Equatable {
    public var template: String
    public var client: Taxpayer
    public var practice: PracticeProfile
    public var services: String
    public var years: [Int]
    public var fee: String
    public var day: String
    /// Preparing returns, or speaking for the client before the IRS.
    public var isPreparation: Bool
    /// Whose taxes the state part is about. The client's address says it, unless somebody chose another.
    public var clientState: Jurisdiction?

    /// Whose law applies: that of the practice.
    public var practiceState: Jurisdiction? { .inAddress(practice.address) }

    public init(
        template: String, client: Taxpayer, practice: PracticeProfile, services: String, years: [Int], fee: String,
        day: String, isPreparation: Bool = true, clientState: Jurisdiction? = nil
    ) {
        self.template = template
        self.client = client
        self.practice = practice
        self.services = services
        self.years = years
        self.fee = fee
        self.day = day
        self.isPreparation = isPreparation
        self.clientState = clientState ?? .inAddress(client.address ?? "")
    }

    /// Every placeholder, what it is called, and its value.
    private var values: [(key: String, name: String, value: String)] {
        [
            ("date", "The date is", Self.longDay(day)),
            ("client", "The client's name is", client.name),
            ("client_address", "The client's address is", client.address ?? ""),
            ("practitioner", "Your name is", practice.name),
            ("firm", "Your firm's name is", practice.firmName.isBlankText ? practice.name : practice.firmName),
            ("firm_address", "Your address is", practice.address),
            ("phone", "Your phone number is", practice.phone),
            ("email", "Your email address is", practice.email),
            ("services", "The list of services is", services),
            ("fee", "The fee is", fee),
            ("years", "The tax years are", TaxYears.text(years)),
            ("scope", "What the work covers is", scope),
            ("credential", "Your credential is", credential),
            ("privilege", "The words on privilege are", privilege),
            ("state_taxes", "The client's state is", clientState.map(Self.stateTaxes) ?? ""),
            ("practice_state", "The state in your address is", practiceState?.nameInText ?? ""),
        ]
    }

    public static var placeholders: [String] {
        [
            "date", "client", "client_address", "practitioner", "firm", "firm_address", "phone", "email", "services",
            "years", "fee", "scope", "credential", "privilege", "state_taxes", "practice_state",
        ].map { "{{\($0)}}" }
    }

    // Form 2848 and its withdrawal: irs.gov/form2848. More time to file is not more time to pay: Form 4868.
    private var scope: String {
        isPreparation
            ? "I prepare the return from the information you give me. Read it before you sign: nothing is filed until you have approved it. "
                + "An extension gives more time to file and not more time to pay. Answering questions from the IRS or a state about the "
                + "return later is new work."
            : "I speak with the IRS for you under a power of attorney, Form 2848, which you sign separately and can withdraw. I cannot "
                + "promise a result. Please keep filing your returns on time and paying new tax as it comes due while I work on this."
    }

    private var credential: String {
        switch practice.designation {
        case .enrolledAgent: "I am an enrolled agent, enrolled to practice before the Internal Revenue Service. I am not an attorney, and this is not legal service."
        case .certifiedPublicAccountant: "I am a certified public accountant. I am not an attorney, and this is not legal service."
        case .attorney: "I am an attorney."
        }
    }

    // 26 U.S.C. 7525(a): only tax advice, only in noncriminal matters before the IRS and in federal court.
    private var privilege: String {
        practice.designation == .attorney
            ? "What you tell me to get legal advice is privileged, with the exceptions that the law makes."
            : "Tax advice may be protected from disclosure in noncriminal tax matters before the IRS and in noncriminal tax cases in federal court "
                + "with the United States (26 U.S.C. 7525). This protection is narrow. Do not count on it for what you give me to prepare a return, for "
                + "state taxes, or in any criminal matter. If you worry about a criminal case, speak with an attorney before you tell me more."
    }

    /// Residents of a territory: IRS Publication 570.
    static func stateTaxes(_ state: Jurisdiction) -> String {
        let examples = state.code == "TX" ? "Texas taxes, such as franchise tax and sales tax," : "The taxes of \(state.nameInText)"
        let form = state.authorization.map { ", for example on \($0)" } ?? ""
        return "\(examples) are part of this work only if they are listed above. "
            + (state.isTerritory ? "People who live there may have to file there, with the IRS, or with both. " : "")
            + "Before I can speak with \(state.agency) for you, you have to authorize me there as well\(form)."
    }

    /// The letter in one pass, so a value that looks like a placeholder stays as
    /// it is. Placeholders nobody knows stay visible.
    public var text: String {
        pieces.map { piece in
            guard case let .placeholder(key) = piece else {
                if case let .plain(text) = piece { return text }
                return ""
            }
            return values.first { $0.key == key }?.value ?? "{{\(key)}}"
        }.joined()
    }

    /// What has to be put right before anyone signs.
    public var problems: [String] {
        let used = pieces.compactMap { if case let .placeholder(key) = $0 { key } else { nil } }
        let empty = values.filter { used.contains($0.key) && $0.value.isBlankText }.map { "\($0.name) empty." }
        let known = Set(values.map(\.key))
        var unknown: [String] = []
        for key in used where !known.contains(key) && !unknown.contains(key) { unknown.append(key) }
        return empty + unknown.map { "{{\($0)}} is not something Advocatra can fill in." }
    }

    private enum Piece {
        case plain(String)
        case placeholder(String)
    }

    private var pieces: [Piece] {
        var found: [Piece] = []
        var rest = template[...]
        while let open = rest.firstRange(of: "{{"), let close = rest[open.upperBound...].firstRange(of: "}}") {
            found.append(.plain(String(rest[..<open.lowerBound])))
            found.append(.placeholder(String(rest[open.upperBound..<close.lowerBound]).tidied))
            rest = rest[close.upperBound...]
        }
        found.append(.plain(String(rest)))
        return found
    }

    static func longDay(_ day: String) -> String {
        let months = [
            "January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
            "November", "December",
        ]
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, months.indices.contains(parts[1] - 1) else { return day }
        return "\(months[parts[1] - 1]) \(parts[2]), \(parts[0])"
    }

    /// A line that starts with "# " is a heading. Not reviewed by a lawyer: the
    /// owner replaces it with his own wording in Settings.
    public static let starterTemplate = """
        {{firm}}
        {{firm_address}}
        {{phone}}

        {{date}}

        {{client}}
        {{client_address}}

        Thank you for choosing me for your tax matters. This letter says what I will do, what I need from you and \
        what it costs. {{credential}}

        # What I will do
        {{services}}

        Tax years: {{years}}

        {{scope}}

        {{state_taxes}}

        Anything not listed here is not part of this engagement. If you need more, we will agree on it in writing first.

        # What I need from you
        Please give me complete and accurate information, keep the records behind it, and send me every letter you \
        receive from the IRS or a state as soon as it arrives. I rely on what you tell me and do not audit it. You remain \
        responsible for your tax returns. If I find an error or something left out, I will tell you and explain what can \
        follow from it.

        # Fee
        {{fee}}

        # Confidentiality
        I keep your information confidential and share it only with your permission or when the law requires or allows it. \
        Federal law limits how I may use and disclose the information for your return (26 U.S.C. 7216). {{privilege}}

        # Your records
        I return your own records when you ask for them. Please keep copies of what you send me and of every return.

        # Ending this engagement
        Either of us may end this engagement in writing at any time. The fee for work already done is still due.

        # The law that applies
        Federal rules apply to my practice before the IRS. For everything else the law of {{practice_state}} governs this letter. \
        If we disagree, we first try to settle it between us. A case that still has to go to court belongs in the courts there.

        # Agreement
        We may sign on paper or on a screen, and a signed copy counts like the original. If this letter is right, please \
        sign and date it below.
        """
}

extension EngagementLetter {
    /// A first draft of the services, for the practitioner to change.
    public static func suggestedServices(for matter: Matter) -> String {
        matter.category == .returnPreparation
            ? "Prepare your \(matter.matterType)." : "Represent you before the IRS in this matter: \(matter.matterType)."
    }
}

public enum Suggestion {
    /// What a field holds after another matter is chosen: the new suggestion, unless somebody has written words of his own.
    public static func next(_ text: String, was old: String?, now new: String?) -> String {
        let written = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return written.isEmpty || written == old ? new ?? "" : text
    }
}
