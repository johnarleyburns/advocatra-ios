// SPDX-License-Identifier: AGPL-3.0-only

/// What a new client's file needs before the work starts, read from the file
/// itself, so there is nothing to tick by hand.
public enum Onboarding {
    public enum Kind: String, Sendable {
        case details = "Taxpayer number and address"
        case matter = "Open a matter"
        case letter = "Signed engagement letter"
        case authorization = "Signed Form 2848 or 8821"
        case identification = "Copy of their ID"
    }

    public struct Step: Sendable, Equatable, Identifiable {
        public let kind: Kind
        public let isDone: Bool
        public var id: String { kind.rawValue }
    }

    public static func steps(for clientId: String, in records: PracticeRecords) -> [Step] {
        guard let client = records.taxpayer(clientId) else { return [] }
        let matters = records.matters(taxpayerId: clientId)
        let types = Set(records.documents(taxpayerId: clientId).filter { $0.awaitingSignatureSince == nil }.map(\.type))
        let known = client.taxpayerIdNumber != nil && !(client.address ?? "").isBlankText

        var steps = [
            Step(kind: .details, isDone: known),
            Step(kind: .matter, isDone: !matters.isEmpty),
            Step(kind: .letter, isDone: types.contains(.engagementLetter)),
        ]
        if matters.contains(where: { $0.category != .returnPreparation }) {
            steps.append(Step(kind: .authorization, isDone: types.contains(.authorization)))
        }
        steps.append(Step(kind: .identification, isDone: types.contains(.identification)))
        return steps
    }
}
