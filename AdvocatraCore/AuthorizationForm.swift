// SPDX-License-Identifier: AGPL-3.0-only
//
// What goes where on Form 2848 (Rev. January 2021) and Form 8821 (Rev. January
// 2021). The boxes are those of the fillable fields in the IRS PDFs that ship
// with the app. When the IRS revises a form, replace the PDF and these together.

public enum AuthorizationKind: String, Sendable, CaseIterable, Identifiable {
    case form2848 = "Form 2848"
    case form8821 = "Form 8821"

    public var id: String { rawValue }
    public var title: String {
        self == .form2848 ? "Power of Attorney" : "Tax Information Authorization"
    }
}

/// One row of line 3.
public struct ActLine: Sendable, Equatable {
    public var description: String
    public var taxForm: String
    public var years: [Int]

    public init(description: String, taxForm: String, years: [Int]) {
        self.description = description
        self.taxForm = taxForm
        self.years = years
    }

    /// A starting point for the practitioner to check.
    public static func suggested(for matter: Matter?) -> ActLine {
        let years = matter?.taxYears ?? []
        return matter?.category == .employmentTax
            ? ActLine(description: "Employment", taxForm: "941", years: years)
            : ActLine(description: "Income", taxForm: "1040", years: years)
    }

    /// Instructions for Form 2848, line 3: penalties that belong to no return.
    public static func civilPenalty(years: [Int]) -> ActLine {
        ActLine(description: "Civil Penalty", taxForm: "Not Applicable", years: years)
    }
}

public struct FormEntry: Sendable, Equatable {
    public enum Content: Sendable, Equatable {
        case text([String])
        case check
        case signature(Signature)
    }

    public let page: Int
    public let box: FormBox
    public let content: Content
}

public struct AuthorizationForm: Sendable, Equatable {
    public enum Problem: String, Sendable, Equatable {
        case practice = "Your name, address and phone are missing. Add them in Settings."
        case credential = "Your credential for Part II is missing. Add it in Settings."
        case clientNumber = "The client has no taxpayer number."
        case clientAddress = "The client has no address."
        case signer = "Say who signs for the business, and their title."
        case matters = "Every line needs a description, a form number and the years. The IRS returns forms without them."
        case tooManyMatters = "The form has room for three lines."
        case yearsTooFarAhead = "The IRS does not record years more than three years ahead."
    }

    public var kind: AuthorizationKind
    public var client: Taxpayer
    public var practice: PracticeProfile
    public var lines: [ActLine]
    /// Who signs for a business, and as what.
    public var signerName = ""
    public var signerTitle = ""
    public var sendsCopies = true
    public var allowsIntermediateServiceProvider = false
    /// Otherwise the IRS revokes earlier authorizations for the same matters.
    public var keepsPriorAuthorizations = false
    public var clientMark: SignedMark?
    public var practitionerMark: SignedMark?

    public init(kind: AuthorizationKind, client: Taxpayer, practice: PracticeProfile, lines: [ActLine]) {
        self.kind = kind
        self.client = client
        self.practice = practice
        self.lines = lines
    }

    // MARK: Checks

    public func problems(today: String) -> [Problem] {
        var found: [Problem] = []
        if [practice.name, practice.address, practice.phone].contains(where: \.isBlankText) { found.append(.practice) }
        if kind == .form2848 {
            let needed = practice.designation == .enrolledAgent ? practice.licenseNumber : practice.jurisdiction
            if needed.isBlankText { found.append(.credential) }
        }
        if identifiers.isEmpty { found.append(.clientNumber) }
        if (client.address ?? "").isBlankText { found.append(.clientAddress) }
        if client.type == .business, signerName.isBlankText || signerTitle.isBlankText { found.append(.signer) }
        if lines.isEmpty
            || lines.contains(where: { $0.description.isBlankText || $0.taxForm.isBlankText || $0.years.isEmpty })
        {
            found.append(.matters)
        }
        if lines.count > 3 { found.append(.tooManyMatters) }
        // Instructions for both forms, line 3: up to 3 years after December 31 of
        // the year in which the IRS receives the form.
        if let thisYear = Int(today.prefix(4)), lines.flatMap(\.years).contains(where: { $0 > thisYear + 3 }) {
            found.append(.yearsTooFarAhead)
        }
        return found
    }

    // MARK: Entries

    public func entries() -> [FormEntry] {
        kind == .form2848 ? entries2848() : entries8821()
    }

    private func entries2848() -> [FormEntry] {
        var page = Sheet()
        page.text(0, 36, 636, 302, 12, client.name)
        page.text(0, 36, 612, 302, 24, client.address, lines: 2)
        for number in identifiers {
            switch number.kind {
            case .ssn: page.text(0, 338, 636, 80, 12, number.formatted)
            case .itin: page.text(0, 421, 636, 76, 12, number.formatted)
            case .ein: page.text(0, 500, 636, 76, 12, number.formatted)
            }
        }
        page.text(0, 338, 612, 123, 12, client.phones.first)

        page.text(0, 36, 564, 266, 12, practice.name)
        page.text(0, 36, 540, 266, 24, practice.address, lines: 2)
        if sendsCopies { page.check(0, 274, 530) }
        page.text(0, 389, 576, 144, 12, cafNumber)
        page.text(0, 378, 564, 155, 12, practice.ptin)
        page.text(0, 413, 552, 120, 12, practice.phone)
        page.text(0, 389, 540, 144, 12, practice.fax)

        for (index, line) in lines.prefix(3).enumerated() {
            let y = 228 - 24 * Double(index)
            page.text(0, 36, y, 266, 24, line.description, lines: 2)
            page.text(0, 302, y, 144, 24, line.taxForm, lines: 2)
            page.text(0, 446, y, 130, 24, Self.periods(line.years), lines: 2)
        }
        if allowsIntermediateServiceProvider { page.check(0, 230, 134) }

        if keepsPriorAuthorizations { page.check(1, 568, 651) }
        page.mark(1, 36, 552, 223, 24, clientMark, date: (274, 72))
        if client.type == .business {
            page.text(1, 360, 552, 216, 24, signerTitle)
            page.text(1, 36, 516, 223, 24, signerName)
            page.text(1, 274, 516, 302, 24, client.name)
        } else {
            page.text(1, 36, 516, 223, 24, client.name)
        }

        page.text(1, 36, 144, 65, 24, practice.designation.rawValue)
        if practice.designation != .enrolledAgent { page.text(1, 101, 144, 79, 24, practice.jurisdiction) }
        page.text(1, 180, 144, 115, 24, practice.licenseNumber)
        page.mark(1, 296, 144, 218, 24, practitionerMark, date: (518, 58))
        return page.entries
    }

    private func entries8821() -> [FormEntry] {
        var page = Sheet()
        page.text(0, 36, 636, 309, 36, [client.name, client.address ?? ""].joined(separator: "\n"), lines: 3)
        page.text(0, 346, 660, 230, 12, identifiers.map(\.formatted).joined(separator: ", "))
        page.text(0, 346, 636, 115, 12, client.phones.first)

        page.text(0, 36, 564, 280, 36, [practice.name, practice.address].joined(separator: "\n"), lines: 3)
        if sendsCopies { page.check(0, 301, 554) }
        page.text(0, 359, 600, 217, 12, cafNumber)
        page.text(0, 344, 588, 232, 12, practice.ptin)
        page.text(0, 384, 576, 192, 12, practice.phone)
        page.text(0, 355, 564, 221, 12, practice.fax)

        if allowsIntermediateServiceProvider { page.check(0, 58, 452) }
        for (index, line) in lines.prefix(3).enumerated() {
            let y = 384 - 24 * Double(index)
            page.text(0, 36, y, 150, 24, line.description, lines: 2)
            page.text(0, 187, y, 130, 24, line.taxForm, lines: 2)
            page.text(0, 318, y, 128, 24, Self.periods(line.years), lines: 2)
            page.text(0, 447, y, 129, 24, "not applicable")
        }
        if keepsPriorAuthorizations { page.check(0, 564, 266) }

        page.mark(0, 58, 132, 370, 24, clientMark, date: (434, 120))
        page.text(0, 58, 96, 374, 24, client.type == .business ? signerName : client.name)
        if client.type == .business { page.text(0, 432, 96, 122, 24, signerTitle) }
        return page.entries
    }

    private var identifiers: [TaxIdentifier] {
        let main = client.taxpayerIdNumber.flatMap { TaxIdentifier($0, for: client.type) }
        let employer =
            client.type == .individual ? client.employerIdNumber.flatMap { TaxIdentifier($0, for: .business) } : nil
        return [main, employer].compactMap(\.self)
    }

    /// Instructions for both forms, line 2: "None" without a CAF number.
    private var cafNumber: String { practice.cafNumber.isBlankText ? "None" : practice.cafNumber }

    /// "2018 thru 2020", as in the instructions.
    static func periods(_ years: [Int]) -> String {
        TaxYears.text(years).split(separator: "-").joined(separator: " thru ")
    }
}

/// Collects entries, leaving out what is empty.
private struct Sheet {
    var entries: [FormEntry] = []

    mutating func text(
        _ page: Int, _ x: Double, _ y: Double, _ width: Double, _ height: Double, _ text: String?, lines: Int = 1
    ) {
        var rows = (text ?? "").split(whereSeparator: \.isNewline).map { String($0).tidied }.filter { !$0.isEmpty }
        while rows.count > lines {
            let first = rows.removeFirst()
            rows[0] = first + ", " + rows[0]
        }
        guard !rows.isEmpty else { return }
        add(page, x, y, width, height, .text(rows))
    }

    mutating func check(_ page: Int, _ x: Double, _ y: Double) { add(page, x, y, 8, 8, .check) }

    mutating func mark(
        _ page: Int, _ x: Double, _ y: Double, _ width: Double, _ height: Double, _ mark: SignedMark?,
        date: (x: Double, width: Double)
    ) {
        guard let mark, !mark.signature.isBlank else { return }
        add(page, x, y, width, height, .signature(mark.signature))
        text(page, date.x, y, date.width, height, CaseDay.american(mark.day))
    }

    private mutating func add(
        _ page: Int, _ x: Double, _ y: Double, _ width: Double, _ height: Double, _ content: FormEntry.Content
    ) {
        entries.append(FormEntry(page: page, box: FormBox(x: x, y: y, width: width, height: height), content: content))
    }
}

extension String {
    var tidied: String { split(whereSeparator: \.isWhitespace).joined(separator: " ") }
    var isBlankText: Bool { allSatisfy(\.isWhitespace) }
}
