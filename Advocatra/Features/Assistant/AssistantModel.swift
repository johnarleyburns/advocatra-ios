// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraStorage
import Foundation
import Observation

/// The assistant that the owner connected with his own key, if any.
@MainActor
@Observable
final class AssistantModel {
    private struct Connection: Codable {
        var service: AssistantService
        var key: String
        var version: AssistantVersion
        var versions: [AssistantVersion]
    }

    private(set) var isWorking = false
    private(set) var problem: String?
    private var connection: Connection?
    private let transport: any HTTPTransport = AssistantTransport()

    init() {
        guard let saved = DeviceSecret.assistant.load() else { return }
        connection = try? JSONDecoder().decode(Connection.self, from: saved)
        // A key for OpenCode, which was taken out on 2026-12-30, has no use here any more.
        if connection == nil { DeviceSecret.assistant.forget() }
    }

    var service: AssistantService? { connection?.service }
    var version: AssistantVersion? { connection?.version }
    var versions: [AssistantVersion] { connection?.versions ?? [] }

    /// Tries the key by asking for the list of models. Nothing of a client is sent.
    func connect(_ service: AssistantService, key: String) async {
        let key = key.trimmed
        guard !isWorking else { return }
        guard key.count > 10, key.allSatisfy({ $0.isASCII && !$0.isWhitespace }) else {
            return problem = "That does not look like a key. Copy it once more from \(service.name)."
        }
        await work(service) {
            let versions = try await KeyedAssistant(service: service, key: key, transport: self.transport).versions()
            try self.keep(Connection(service: service, key: key, version: versions[0], versions: versions))
        }
    }

    func choose(_ version: AssistantVersion) {
        guard var changed = connection else { return }
        changed.version = version
        try? keep(changed)
    }

    /// Forgets the key. It stays valid until it is deleted at the service.
    func disconnect() {
        DeviceSecret.assistant.forget()
        connection = nil
        problem = nil
    }

    func ask(_ brief: String) async -> MatterAnswer? {
        guard let connection, !isWorking else { return nil }
        var answer: MatterAnswer?
        await work(connection.service) {
            let assistant = KeyedAssistant(
                service: connection.service, key: connection.key, version: connection.version, transport: self.transport)
            answer = try MatterAnswer(reading: await assistant.answer(MatterBrief.question(brief)))
        }
        return answer
    }

    private func keep(_ connection: Connection) throws {
        try DeviceSecret.assistant.store(JSONEncoder().encode(connection))
        self.connection = connection
    }

    private func work(_ service: AssistantService, _ job: () async throws -> Void) async {
        problem = nil
        isWorking = true
        defer { isWorking = false }
        do {
            try await job()
        } catch let trouble as AssistantTrouble {
            problem = trouble.text(service.name)
        } catch is CancellationError {
            // The person went away.
        } catch {
            problem = "The key could not be kept on this device. It needs a passcode for that."
        }
    }
}
