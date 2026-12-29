// SPDX-License-Identifier: AGPL-3.0-only
//
// Sources: the forms are those opened on the agencies' own sites, listed in docs/STATE-FORMS.md. The agencies are after the
// list of the Federation of Tax Administrators (taxadmin.org) and, for the territories, IRS Publication 570.
// Oregon: ORS 673.605 to 673.740 as changed by SB 1510 (2026), oregon.gov/obtp. Checked on 2026-12-29.
import Foundation

/// A state, the District of Columbia or a territory, as an engagement letter needs it.
public struct Jurisdiction: Sendable, Equatable, Identifiable {
    /// Two letters, as in an address.
    public let code: String
    public let name: String
    /// "the Texas Comptroller of Public Accounts"
    public let agency: String
    /// The agency's own power of attorney, where it was opened and read. Nil where that is still to do.
    public let authorization: String?

    public var id: String { code }
    public var isTerritory: Bool { ["PR", "GU", "VI", "AS", "MP"].contains(code) }
    /// For the middle of a sentence.
    public var nameInText: String { ["DC", "VI", "MP"].contains(code) ? "the \(name)" : name }

    private init(_ code: String, _ name: String, _ agency: String, _ authorization: String? = nil) {
        (self.code, self.name, self.agency, self.authorization) = (code, name, agency.hasPrefix("Maine") ? agency : "the " + agency, authorization)
    }

    public static func with(code: String) -> Jurisdiction? { all.first { $0.code == code.uppercased() } }

    /// The one in the last line that has one: two letters before a ZIP code or at the end, or the name written out.
    public static func inAddress(_ address: String) -> Jurisdiction? {
        for line in address.split(whereSeparator: \.isNewline).reversed() {
            var words = line.split { $0 == " " || $0 == "," || $0 == "." }.map(String.init)
            if let last = words.last, words.count > 1, last.allSatisfy({ $0.isNumber || $0 == "-" }) { words.removeLast() }
            if let last = words.last, last.count == 2, last == last.uppercased(), let found = with(code: last) { return found }
            let text = words.joined(separator: " ").lowercased()
            // The longest name first, so that West Virginia is not Virginia.
            if let found = all.sorted(by: { $0.name.count > $1.name.count }).first(where: { text.hasSuffix(" " + $0.name.lowercased()) || text == $0.name.lowercased() }) {
                return found
            }
        }
        return nil
    }

    /// What the practitioner has to do first, which is not for the client's letter.
    public func reminder(for designation: Designation, preparesReturns: Bool) -> String? {
        guard code == "OR", preparesReturns, designation == .enrolledAgent else { return nil }
        return "Oregon: an enrolled agent registers with the Board of Tax Practitioners before preparing Oregon personal income tax returns for pay."
    }

    public static let all: [Jurisdiction] = [
        .init("AL", "Alabama", "Alabama Department of Revenue", "Form 2848A"),
        .init("AK", "Alaska", "Alaska Department of Revenue"),
        .init("AZ", "Arizona", "Arizona Department of Revenue", "Form 285"),
        .init("AR", "Arkansas", "Arkansas Department of Finance and Administration"),
        .init("CA", "California", "California Franchise Tax Board", "Form FTB 3520-PIT for a person"),
        .init("CO", "Colorado", "Colorado Department of Revenue"),
        .init("CT", "Connecticut", "Connecticut Department of Revenue Services", "Form LGL-001"),
        .init("DE", "Delaware", "Delaware Division of Revenue"),
        .init("DC", "District of Columbia", "District of Columbia Office of Tax and Revenue", "Form D-2848"),
        .init("FL", "Florida", "Florida Department of Revenue", "Form DR-835"),
        .init("GA", "Georgia", "Georgia Department of Revenue"),
        .init("HI", "Hawaii", "Hawaii Department of Taxation"),
        .init("ID", "Idaho", "Idaho State Tax Commission"),
        .init("IL", "Illinois", "Illinois Department of Revenue", "Form IL-2848"),
        .init("IN", "Indiana", "Indiana Department of Revenue", "Form POA-1"),
        .init("IA", "Iowa", "Iowa Department of Revenue"),
        .init("KS", "Kansas", "Kansas Department of Revenue", "Form DO-10"),
        .init("KY", "Kentucky", "Kentucky Department of Revenue", "Form 20A100"),
        .init("LA", "Louisiana", "Louisiana Department of Revenue"),
        .init("ME", "Maine", "Maine Revenue Services", "Form 2848-ME"),
        .init("MD", "Maryland", "Comptroller of Maryland"),
        .init("MA", "Massachusetts", "Massachusetts Department of Revenue"),
        .init("MI", "Michigan", "Michigan Department of Treasury"),
        .init("MN", "Minnesota", "Minnesota Department of Revenue"),
        .init("MS", "Mississippi", "Mississippi Department of Revenue", "Form 21-002"),
        .init("MO", "Missouri", "Missouri Department of Revenue", "Form 2827"),
        .init("MT", "Montana", "Montana Department of Revenue", "Form POA"),
        .init("NE", "Nebraska", "Nebraska Department of Revenue", "Form 33"),
        .init("NV", "Nevada", "Nevada Department of Taxation"),
        .init("NH", "New Hampshire", "New Hampshire Department of Revenue Administration"),
        .init("NJ", "New Jersey", "New Jersey Division of Taxation", "Form M-5008-R"),
        .init("NM", "New Mexico", "New Mexico Taxation and Revenue Department"),
        .init("NY", "New York", "New York State Department of Taxation and Finance", "Form POA-1"),
        .init("NC", "North Carolina", "North Carolina Department of Revenue", "Form GEN-58"),
        .init("ND", "North Dakota", "North Dakota Office of State Tax Commissioner", "Form 500"),
        .init("OH", "Ohio", "Ohio Department of Taxation", "Form TBOR 1"),
        .init("OK", "Oklahoma", "Oklahoma Tax Commission", "Form BT-129"),
        .init("OR", "Oregon", "Oregon Department of Revenue"),
        .init("PA", "Pennsylvania", "Pennsylvania Department of Revenue", "Form REV-677"),
        .init("RI", "Rhode Island", "Rhode Island Division of Taxation", "Form RI-2848"),
        .init("SC", "South Carolina", "South Carolina Department of Revenue", "Form SC2848"),
        .init("SD", "South Dakota", "South Dakota Department of Revenue"),
        .init("TN", "Tennessee", "Tennessee Department of Revenue", "its Power of Attorney form"),
        .init("TX", "Texas", "Texas Comptroller of Public Accounts", "Form 01-137"),
        .init("UT", "Utah", "Utah State Tax Commission"),
        .init("VT", "Vermont", "Vermont Department of Taxes", "Form PA-1"),
        .init("VA", "Virginia", "Virginia Department of Taxation"),
        .init("WA", "Washington", "Washington State Department of Revenue", "its Confidential Tax Information Authorization"),
        .init("WV", "West Virginia", "West Virginia Tax Division", "Form WV-2848"),
        .init("WI", "Wisconsin", "Wisconsin Department of Revenue", "Form A-222"),
        .init("WY", "Wyoming", "Wyoming Department of Revenue"),
        .init("PR", "Puerto Rico", "Puerto Rico Department of the Treasury", "Form AS 2745-A"),
        .init("GU", "Guam", "Guam Department of Revenue and Taxation"),
        .init("VI", "U.S. Virgin Islands", "Virgin Islands Bureau of Internal Revenue"),
        .init("AS", "American Samoa", "American Samoa Tax Office"),
        .init("MP", "Northern Mariana Islands", "Northern Mariana Islands Division of Revenue and Taxation", "IRS Form 2848"),
    ]
}
