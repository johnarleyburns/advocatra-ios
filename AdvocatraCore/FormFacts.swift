// SPDX-License-Identifier: AGPL-3.0-only

/// What the records already know and forms ask for. A fact that is missing or
/// cannot be read with certainty is nil, and the box stays empty.
public struct FormFacts: Sendable, Equatable {
    public static let keys: Set<String> = [
        "name", "first", "last", "lastFirst", "person", "business", "tin", "ssn", "ssn1", "ssn2", "ssn3", "ein", "personEin",
        "businessEin", "street", "city", "state", "zip", "cityStateZip", "addressLine", "personAddress", "businessAddress",
        "nameAddress", "nameAddressLine", "phone", "phoneArea", "phoneNumber", "email", "years", "year", "year2", "rep.name",
        "rep.street", "rep.city", "rep.state", "rep.zip", "rep.phone", "rep.caf", "rep.ptin", "rep.designation",
        "rep.cityStateZip", "rep.email", "personPhone", "personEmail", "birthDate", "spouse.name",
        "spouse.first", "spouse.last", "spouse.lastFirst", "spouse.ssn", "spouse.ssn1", "spouse.ssn2", "spouse.ssn3",
        "partner.first", "partner.last", "partner.ssn", "partner.birthDate", "partner.phone",
    ]

    private var facts: [String: String] = [:]

    public subscript(key: String) -> String? { facts[key].flatMap { $0.isBlankText ? nil : $0 } }

    public init(client: Taxpayer, matter: Matter?, practice: PracticeProfile) {
        let individual = client.type == .individual
        let address = Address(client.address ?? "")
        facts["name"] = client.name
        facts["street"] = address.street
        facts["city"] = address.city
        facts["state"] = address.state
        facts["zip"] = address.zip
        facts["cityStateZip"] = address.last
        facts["addressLine"] = address.rows.joined(separator: ", ")
        facts["nameAddress"] = ([client.name] + address.rows).joined(separator: "\n")
        facts["nameAddressLine"] = ([client.name] + address.rows).joined(separator: ", ")
        facts["email"] = client.emails.first

        let number = client.taxpayerIdNumber.flatMap { TaxIdentifier($0, for: client.type) }
        let employer = client.employerIdNumber.flatMap { TaxIdentifier($0, for: .business) }
        facts["tin"] = number?.formatted
        facts["ein"] = individual ? employer?.formatted : number?.formatted
        if individual {
            facts["person"] = client.name
            facts["personAddress"] = facts["addressLine"]
            facts["personEin"] = employer?.formatted
            facts["ssn"] = number?.formatted
            facts["personPhone"] = client.phones.first
            facts["personEmail"] = client.emails.first
            facts["birthDate"] = client.birthDate.map(CaseDay.american)
            addParts(number: number, name: client.name, to: "")
            if let spouse = client.spouse {
                // "partner" is the spouse of anyone, whom a financial statement asks about.
                // "spouse" is one who owes or files too.
                for role in matter?.isJoint == true ? ["partner.", "spouse."] : ["partner."] {
                    let number = spouse.taxpayerIdNumber.flatMap { TaxIdentifier($0, for: .individual) }
                    facts[role + "name"] = spouse.name
                    facts[role + "ssn"] = number?.formatted
                    facts[role + "birthDate"] = spouse.birthDate.map(CaseDay.american)
                    facts[role + "phone"] = spouse.phone
                    addParts(number: number, name: spouse.name, to: role)
                }
            }
        } else {
            facts["business"] = client.name
            facts["businessAddress"] = facts["addressLine"]
            facts["businessEin"] = number?.formatted
        }

        if let phone = client.phones.first {
            facts["phone"] = phone
            let digits = phone.filter { $0.isASCII && $0.isNumber }
            if digits.count == 10 {
                facts["phoneArea"] = String(digits.prefix(3))
                facts["phoneNumber"] = "\(digits.dropFirst(3).prefix(3))-\(digits.suffix(4))"
            }
        }
        let years = matter?.taxYears.sorted() ?? []
        facts["years"] = TaxYears.text(years)
        if years.count == 1 {
            facts["year"] = String(years[0])
            facts["year2"] = String(String(years[0]).suffix(2))
        }

        let office = Address(practice.address)
        facts["rep.name"] = practice.name
        facts["rep.street"] = office.street
        facts["rep.city"] = office.city
        facts["rep.state"] = office.state
        facts["rep.zip"] = office.zip
        facts["rep.cityStateZip"] = office.last
        facts["rep.email"] = practice.email
        facts["rep.designation"] = practice.designation.title
        facts["rep.phone"] = practice.phone
        facts["rep.caf"] = practice.cafNumber
        facts["rep.ptin"] = practice.ptin
    }

    private mutating func addParts(number: TaxIdentifier?, name: String, to role: String) {
        if let digits = number?.digits {
            facts[role + "ssn1"] = String(digits.prefix(3))
            facts[role + "ssn2"] = String(digits.dropFirst(3).prefix(2))
            facts[role + "ssn3"] = String(digits.suffix(4))
        }
        // The last word is taken as the last name. The person can change it.
        let words = name.split(separator: " ").map(String.init)
        if words.count > 1, let last = words.last {
            facts[role + "first"] = words.dropLast().joined(separator: " ")
            facts[role + "last"] = last
            facts[role + "lastFirst"] = "\(last), \(words.dropLast().joined(separator: " "))"
        }
    }

    /// "2 Oak Avenue / Dallas, TX 75201" in its parts.
    private struct Address {
        var rows: [String]
        var street: String?
        var city: String?
        var state: String?
        var zip: String?
        var last: String?

        init(_ text: String) {
            rows = text.split(whereSeparator: \.isNewline).map { String($0).tidied }.filter { !$0.isEmpty }
            guard rows.count > 1, let end = rows.last, let comma = end.lastIndex(of: ",") else { return }
            let parts = end[end.index(after: comma)...].split(separator: " ")
            guard parts.count == 2, parts[0].count == 2, parts[0].allSatisfy(\.isLetter),
                parts[1].count == 5 || parts[1].count == 10, parts[1].allSatisfy({ $0.isNumber || $0 == "-" })
            else { return }
            street = rows.dropLast().joined(separator: ", ")
            city = String(end[..<comma]).tidied
            state = parts[0].uppercased()
            zip = String(parts[1])
            last = end
        }
    }
}
