// SPDX-License-Identifier: AGPL-3.0-only

/// Who among the clients, present and former, has something in common with this one. It only finds what is written
/// down: whether there is a conflict (31 CFR 10.29(a)) is for the practitioner to judge.
public enum ConflictSearch {
    public struct Match: Sendable, Equatable, Identifiable {
        public let client: Taxpayer
        public let reasons: [String]
        public var id: String { client.id }
    }

    public static func matches(for clientId: String, in records: PracticeRecords) -> [Match] {
        guard let client = records.taxpayer(clientId) else { return [] }
        return records.clients(matching: "").filter { $0.id != clientId }.compactMap { other in
            let reasons = reasons(client, other, records)
            return reasons.isEmpty ? nil : Match(client: other, reasons: reasons)
        }.enumerated().sorted { ($1.element.reasons.count, $0.offset) < ($0.element.reasons.count, $1.offset) }.map(\.element)
    }

    private static func reasons(_ client: Taxpayer, _ other: Taxpayer, _ records: PracticeRecords) -> [String] {
        var found: [String] = []
        let (name, theirs) = (plain(client.name), plain(other.name))
        let (spouse, theirSpouse) = (client.spouse.map { plain($0.name) } ?? "", other.spouse.map { plain($0.name) } ?? "")
        let numbers = Set([client.taxpayerIdNumber, client.employerIdNumber].compactMap { $0.map(digits) }.filter { !$0.isEmpty })
        if [other.taxpayerIdNumber, other.employerIdNumber].contains(where: { $0.map { numbers.contains(digits($0)) } ?? false }) {
            found.append("Same taxpayer number")
        }
        let isSpouse = !spouse.isEmpty && spouse == theirs
        let isTheirSpouse = !theirSpouse.isEmpty && theirSpouse == name
        if name == theirs { found.append("Same name") }
        if isSpouse { found.append("The spouse has this name") }
        if isTheirSpouse { found.append("Their spouse has this name") }
        if !spouse.isEmpty, spouse == theirSpouse { found.append("Same spouse") }
        if name != theirs, !isSpouse, !isTheirSpouse {
            switch (client.type, other.type) {
            case (.individual, .individual):
                if let last = last(name), last == self.last(theirs) { found.append("Same last name") }
            case (.individual, .business):
                if let last = last(name), theirs.split(separator: " ").contains(Substring(last)) { found.append("Has the last name in its own") }
            case (.business, .individual):
                if let last = last(theirs), name.split(separator: " ").contains(Substring(last)) { found.append("Their last name is in this name") }
            case (.business, .business): break
            }
        }
        if let address = client.address.map(plain), !address.isEmpty, address == other.address.map(plain) { found.append("Same address") }
        let phones = Set(client.phones.map(lastTen).filter { !$0.isEmpty })
        if other.phones.contains(where: { phones.contains(lastTen($0)) }) { found.append("Same phone number") }
        let emails = Set(client.emails.map { $0.tidied.lowercased() })
        if other.emails.contains(where: { emails.contains($0.tidied.lowercased()) }) { found.append("Same email address") }
        if names(client.name, in: other, records) || names(other.name, in: client, records) { found.append("Named in the notes") }
        return found
    }

    /// In the notes of the client or of a matter.
    private static func names(_ name: String, in client: Taxpayer, _ records: PracticeRecords) -> Bool {
        let name = plain(name)
        guard name.count > 3 else { return false }
        return ([client.notes] + records.matters(taxpayerId: client.id).map(\.notes)).contains {
            $0.map { " \(plain($0)) ".contains(" \(name) ") } ?? false
        }
    }

    /// Lower case, words and numbers only.
    private static func plain(_ text: String) -> String {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    private static func last(_ name: String) -> String? {
        name.split(separator: " ").filter { !["jr", "sr", "ii", "iii", "iv"].contains($0) }.last.map(String.init).flatMap { $0.count > 1 ? $0 : nil }
    }

    private static func digits(_ text: String) -> String { text.filter(\.isNumber) }
    private static func lastTen(_ phone: String) -> String { String(digits(phone).suffix(10)) }
}
