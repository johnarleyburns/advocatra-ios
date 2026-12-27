// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Synchronization
import Testing

@testable import AdvocatraCore

/// Answers from a script and remembers what it was asked.
private final class FakeTransport: HTTPTransport {
    private let asked = Mutex<[HTTPRequest]>([])
    private let answer: @Sendable (HTTPRequest) throws -> HTTPResponse
    var requests: [HTTPRequest] { asked.withLock { $0 } }

    init(_ answer: @escaping @Sendable (HTTPRequest) throws -> HTTPResponse) { self.answer = answer }

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        asked.withLock { $0.append(request) }
        return try answer(request)
    }
}

@Suite struct AssistantTests {
    private static let key = "sk-made-up-0123456789"
    private let question = AssistantQuestion(instructions: "Sort.", material: "A case", schema: #"{"type":"object"}"#)

    private static func models(_ service: AssistantService) -> String {
        switch service {
        case .claude: #"""
            {"data":[{"type":"model","id":"claude-opus-9","display_name":"Claude Opus 9","created_at":"2031-02-01T00:00:00Z"},
            {"type":"model","id":"claude-sonnet-9","display_name":"Claude Sonnet 9","created_at":"2031-01-01T00:00:00Z"}],"has_more":false}
            """#
        case .openAI: #"""
            {"object":"list","data":[{"id":"gpt-9-pro","created":2000000300},{"id":"gpt-9","created":2000000200},
            {"id":"gpt-9-2031-01-01","created":2000000200},{"id":"gpt-9-realtime","created":2000000400},
            {"id":"gpt-3.5-turbo","created":1},{"id":"whisper-1","created":2},{"id":"gpt-8","created":1900000000}]}
            """#
        case .openCode: #"""
            {"object":"list","data":[{"id":"kimi-k9","name":"Kimi K9","created":2000000300,"api":{"chat-completions":{"base_url":"https://elsewhere.example"}}},
            {"id":"claude-sonnet-9","name":"Claude Sonnet 9","created":2000000200,"api":{"messages":{}}},
            {"id":"gpt-9","name":"GPT 9","created":2000000100,"api":{"responses":{}}},
            {"id":"big-free","created":2000000900,"api":{"chat-completions":{}}},{"id":"eyes","created":3,"api":{"embeddings":{}}}]}
            """#
        }
    }

    private static func reply(_ text: String, to request: HTTPRequest) throws -> Data {
        let path = request.url.path
        let answer: [String: Any] = if path.hasSuffix("/messages") {
            ["content": [["type": "thinking", "thinking": "{x}"], ["type": "text", "text": text]], "stop_reason": "end_turn"]
        } else if path.hasSuffix("/responses") {
            ["status": "completed", "output": [
                ["type": "reasoning"], ["type": "message", "content": [["type": "output_text", "text": text]]],
            ]]
        } else {
            ["choices": [["message": ["content": text], "finish_reason": "stop"]]]
        }
        return try JSONSerialization.data(withJSONObject: answer)
    }

    @Test(arguments: AssistantService.allCases)
    func eachServiceGetsTheKeyAndTheQuestionInItsOwnWay(service: AssistantService) async throws {
        let server = FakeTransport { request in
            HTTPResponse(
                status: 200,
                body: request.method == .get
                    ? Data(Self.models(service).utf8) : try Self.reply("Here it is: {\"ok\":true}", to: request))
        }
        let versions = try await KeyedAssistant(service: service, key: Self.key, transport: server).versions()
        #expect(versions.count >= 2)
        for version in versions {
            let answer = try await KeyedAssistant(service: service, key: Self.key, version: version, transport: server)
                .answer(question)
            #expect(String(decoding: answer, as: UTF8.self) == "{\"ok\":true}")
        }
        #expect(server.requests.count == versions.count + 1)
        #expect(
            server.requests.allSatisfy {
                AssistantService.reaches($0.url) && $0.headers["Authorization"] == "Bearer \(Self.key)"
                    && !$0.url.absoluteString.contains(Self.key)
            })
        let bodies = server.requests.dropFirst().map { String(decoding: $0.body, as: UTF8.self) }
        #expect(bodies.allSatisfy { $0.contains("A case") && !$0.contains(Self.key) })
        if service == .openAI { #expect(bodies.allSatisfy { $0.contains("\"store\":false") }) }
    }

    @Test(arguments: [
        (401, "", AssistantTrouble.wrongKey), (402, "", .noCredit), (429, "", .busy), (529, "", .busy),
        (400, "Your credit balance is too low", .noCredit), (302, "", .unreadable), (200, "<html>", .unreadable),
    ])
    func whatWentWrongIsSaidInWords(status: Int, body: String, expected: AssistantTrouble) async throws {
        let server = FakeTransport { _ in HTTPResponse(status: status, body: Data(body.utf8)) }
        await #expect(throws: expected) {
            try await KeyedAssistant(service: .claude, key: Self.key, transport: server).versions()
        }
    }
}
