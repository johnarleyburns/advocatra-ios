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
        case .gemini: #"""
            {"models":[{"name":"models/gemini-3.9-flash","displayName":"Gemini 3.9 Flash","supportedGenerationMethods":["generateContent"]},
            {"name":"models/gemini-9-carbon","displayName":"Gemini Carbon","supportedGenerationMethods":["generateContent","countTokens"]},
            {"name":"models/gemini-9-neon","displayName":"Gemini Neon","supportedGenerationMethods":["generateContent"]},
            {"name":"models/gemini-9-neon-001","displayName":"Gemini Neon 001","supportedGenerationMethods":["generateContent"]},
            {"name":"models/gemini-9-neon-image","supportedGenerationMethods":["generateContent"]},
            {"name":"models/gemini-9-live","supportedGenerationMethods":["bidiGenerateContent"]},
            {"name":"models/gemma-9","supportedGenerationMethods":["generateContent"]}]}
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
            ["candidates": [["content": ["parts": [["text": "{x}", "thought": true], ["text": text]]], "finishReason": "STOP"]]]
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
                AssistantService.reaches($0.url)
                    && (service == .gemini ? $0.headers["x-goog-api-key"] == Self.key && $0.headers["Authorization"] == nil
                        : $0.headers["Authorization"] == "Bearer \(Self.key)")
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

    /// Google lists old models first, a thousand to a page.
    @Test func theNewestGeminiModelsAreFoundOnTheLastPage() async throws {
        let server = FakeTransport { request in
            let isSecond = request.url.absoluteString.contains("pageToken=next%2B2")
            let model = isSecond ? "gemini-9-neon" : "gemini-3.9-flash"
            let more = isSecond ? "" : #","nextPageToken":"next+2""#
            return HTTPResponse(
                status: 200, body: Data(#"{"models":[{"name":"models/\#(model)","supportedGenerationMethods":["generateContent"]}]\#(more)}"#.utf8))
        }
        let versions = try await KeyedAssistant(service: .gemini, key: Self.key, transport: server).versions()
        #expect(versions.map(\.id) == ["gemini-9-neon", "gemini-3.9-flash"])
    }

    @Test(arguments: [
        (400, #"{"error":{"message":"API key not valid. Please pass a valid API key.","details":[{"reason":"API_KEY_INVALID"}]}}"#, AssistantTrouble.wrongKey),
        (400, "The input token count exceeds the maximum", .tooLong),
        (200, #"{"promptFeedback":{"blockReason":"PROHIBITED_CONTENT"}}"#, .refused),
        (200, #"{"candidates":[{"finishReason":"SPII"}]}"#, .refused),
        (200, #"{"candidates":[{"content":{"parts":[{"text":"{"}]},"finishReason":"MAX_TOKENS"}]}"#, .tooLong),
    ])
    func whatGeminiSaysNoTo(status: Int, body: String, expected: AssistantTrouble) async throws {
        let server = FakeTransport { _ in HTTPResponse(status: status, body: Data(body.utf8)) }
        let version = AssistantVersion(id: "gemini-9-neon", name: "Gemini Neon", dialect: .generate)
        await #expect(throws: expected) {
            try await KeyedAssistant(service: .gemini, key: Self.key, version: version, transport: server).answer(question)
        }
    }

    /// ai.google.dev/gemini-api/terms: people at Google may read what a free key sends.
    @Test func aFreeKeyForGeminiIsWarnedAbout() {
        #expect(AssistantService.gemini.warning?.contains("billing") == true)
        #expect(AssistantService.claude.warning == nil && AssistantService.openAI.warning == nil)
        #expect(AssistantService.allCases.map(\.company) == ["Anthropic", "OpenAI", "Google"])
        #expect(!AssistantService.reaches(URL(string: "https://opencode.ai/inference/v1/models")!))
    }
}
