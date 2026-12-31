// SPDX-License-Identifier: AGPL-3.0-only

/// What a new client's file needs before the work starts, read from the file
/// itself, so there is nothing to tick by hand.
public enum Onboarding {
    public enum Kind: String, Sendable {
        case details = "Taxpayer number and address"
        case matter = "Open a matter"
        case letter = "Signed engagement letter"
        case authorization = "Client authorization for the IRS"
        case identification = "Copy or check of their ID"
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
            steps.append(Step(kind: .authorization, isDone: records.authorization(of: clientId).isDone))
        }
        steps.append(Step(kind: .identification, isDone: types.contains(.identification) || records.taxpayer(clientId)?.identityCheck != nil))
        return steps
    }
}
