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

    public init(
        template: String, client: Taxpayer, practice: PracticeProfile, services: String, years: [Int], fee: String,
        day: String
    ) {
        self.template = template
        self.client = client
        self.practice = practice
        self.services = services
        self.years = years
        self.fee = fee
        self.day = day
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
        ]
    }

    public static var placeholders: [String] {
        [
            "date", "client", "client_address", "practitioner", "firm", "firm_address", "phone", "email", "services",
            "years", "fee",
        ].map { "{{\($0)}}" }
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

    private static func longDay(_ day: String) -> String {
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
        what it costs.

        # What I will do

        {{services}}

        Tax years: {{years}}

        Anything not listed here is not part of this engagement. If you need more, we will agree on it in writing first.

        # What I need from you

        Please give me complete and accurate information, and send me every letter you receive from the IRS or a state \
        as soon as it arrives. I rely on what you tell me and do not audit it. You remain responsible for your tax \
        returns, so please read them before you sign.

        # Fee

        {{fee}}

        # Confidentiality

        I keep your information confidential and share it only with your permission or when the law requires it.

        # Ending this engagement

        Either of us may end this engagement in writing at any time. The fee for work already done is still due.

        # Agreement

        If this letter is right, please sign and date it below.
        """
}
