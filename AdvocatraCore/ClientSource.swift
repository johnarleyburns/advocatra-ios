// SPDX-License-Identifier: AGPL-3.0-only

/// Where clients come from: a tax clinic, a colleague, another firm. The
/// practitioner keeps the list.
public struct ClientSource: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    static let starters = [
        ClientSource(id: "tax-clinic", name: "Tax clinic"),
        ClientSource(id: "internal-referral", name: "Internal referral"),
        ClientSource(id: "external-referral", name: "External referral"),
    ]
}

extension PracticeRecords {
    /// The starters until the list is first changed.
    public var clientSources: [ClientSource] { sources ?? ClientSource.starters }

    public func source(of clientId: String) -> ClientSource? {
        taxpayer(clientId)?.sourceId.flatMap { id in clientSources.first { $0.id == id } }
    }

    public func clientCount(sourceId: String) -> Int { taxpayers.count { $0.sourceId == sourceId } }

    public mutating func save(_ source: ClientSource) {
        var list = clientSources
        list.replaceOrAppend(source)
        sources = list
    }

    /// False, and nothing changes, while a client has it.
    @discardableResult
    public mutating func deleteSource(_ id: String) -> Bool {
        guard clientCount(sourceId: id) == 0 else { return false }
        sources = clientSources.filter { $0.id != id }
        return true
    }
}
