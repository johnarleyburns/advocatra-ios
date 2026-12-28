// SPDX-License-Identifier: AGPL-3.0-only

/// One thing about the practitioner that forms and callers ask for, ready to copy.
public struct PracticeFact: Sendable, Equatable, Identifiable {
    public let label: String
    public let value: String
    public var id: String { label }
}

extension PracticeProfile {
    /// What has been entered: the numbers first, because nobody knows those by heart.
    public var facts: [PracticeFact] {
        [
            (licenseLabel, licenseNumber), ("PTIN", ptin), ("CAF number", cafNumber), ("Name", name), ("Firm", firmName),
            ("Address", address), ("Phone", phone), ("Fax", fax), ("Email", email),
        ].compactMap { label, value in
            // Line by line, so that an address keeps its lines.
            let value = value.split(whereSeparator: \.isNewline).map { String($0).tidied }.filter { !$0.isEmpty }
                .joined(separator: "\n")
            return value.isEmpty ? nil : PracticeFact(label: label, value: value)
        }
    }

    private var licenseLabel: String {
        let state = jurisdiction.tidied
        switch designation {
        case .enrolledAgent: return "EA number"
        case .attorney: return state.isEmpty ? "Bar number" : "\(state) bar number"
        case .certifiedPublicAccountant: return state.isEmpty ? "CPA license number" : "\(state) CPA license number"
        }
    }
}
