// SPDX-License-Identifier: AGPL-3.0-only
//
// The same as in Saldima, by the same author.
import Foundation

/// Any large model, whoever runs it. It gets a question and returns JSON. What
/// that JSON means, and whether it can be true, is checked by whoever asked.
public protocol Assistant: Sendable {
    /// As people know it: "Claude".
    var name: String { get }
    func answer(_ question: AssistantQuestion) async throws -> Data
}

public struct AssistantQuestion: Equatable, Sendable {
    /// What to do. Written by us.
    public let instructions: String
    /// What to do it with. It can hold a stranger's words, so it is never an order.
    public let material: String
    /// The JSON schema of the answer.
    public let schema: String

    public init(instructions: String, material: String, schema: String) {
        self.instructions = instructions
        self.material = material
        self.schema = schema
    }
}

/// Why there is no answer, in words for a person.
public enum AssistantTrouble: Error, Equatable, Sendable {
    case offline
    case wrongKey
    case noCredit
    case busy
    case tooLong
    case refused
    case modelGone
    case unreadable

    public func text(_ name: String) -> String {
        switch self {
        case .offline: "No connection to \(name). Please try again when you are online."
        case .wrongKey: "\(name) does not accept this key. Was it copied whole, and is it still valid?"
        case .noCredit: "Your account at \(name) has no credit left. Add some on its website."
        case .busy: "\(name) is busy, or you have reached a limit there. Please try again in a few minutes."
        case .tooLong: "That was too much for this model at once. Choose a larger one in Settings."
        case .refused: "\(name) did not want to answer this."
        case .modelGone: "This model cannot be used with your key. Choose another one in Settings."
        case .unreadable: "The answer from \(name) could not be used. Nothing was changed. Please try again."
        }
    }
}

/// Services that people can use with a key of their own.
public enum AssistantService: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude, openAI, gemini

    public var id: Self { self }

    public var name: String {
        switch self {
        case .claude: "Claude"
        case .openAI: "OpenAI"
        case .gemini: "Gemini"
        }
    }

    private static let hosts: Set<String> = ["api.anthropic.com", "api.openai.com", "generativelanguage.googleapis.com"]

    public static func reaches(_ url: URL) -> Bool { url.scheme == "https" && url.host.map(hosts.contains) == true }

    /// Whom the data goes to.
    public var company: String {
        switch self {
        case .claude: "Anthropic"
        case .openAI: "OpenAI"
        case .gemini: "Google"
        }
    }

    /// What to know before a key is used for clients. Read on 2026-12-30: ai.google.dev/gemini-api/terms.
    public var warning: String? {
        self == .gemini
            ? "Use a key of a Google Cloud project with billing turned on. With a free key Google uses what you send for its products, and people there may "
                + "read it. Advocatra cannot see which kind yours is. Google may also hold data for a short time in any country where it has facilities."
            : nil
    }

    public var keyPage: URL {
        switch self {
        case .claude: URL(string: "https://platform.claude.com/settings/keys")!
        case .openAI: URL(string: "https://platform.openai.com/api-keys")!
        case .gemini: URL(string: "https://aistudio.google.com/api-keys")!
        }
    }
}

public struct AssistantVersion: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The way one asks.
    enum Dialect: String, Codable, Sendable { case messages, responses, generate }

    public let id: String
    public let name: String
    let dialect: Dialect
}

/// One service, with the person's key. The key goes to that service and nowhere else.
public struct KeyedAssistant: Assistant {
    let service: AssistantService
    let key: String
    /// Nil only while the list of models is asked for.
    var version: AssistantVersion?
    let transport: any HTTPTransport

    public init(service: AssistantService, key: String, version: AssistantVersion? = nil, transport: any HTTPTransport) {
        self.service = service
        self.key = key
        self.version = version
        self.transport = transport
    }

    public var name: String { service.name }

    // MARK: Models

    /// The usable ones, the best first guess on top.
    public func versions() async throws -> [AssistantVersion] {
        if service == .gemini { return try await geminiVersions() }
        let address = switch service {
        case .claude: "https://api.anthropic.com/v1/models?limit=100"
        default: "https://api.openai.com/v1/models"
        }
        let body = try await send(HTTPRequest(get: URL(string: address)!, headers: headers))
        guard let list = try? JSONDecoder().decode(ModelList.self, from: body) else { throw AssistantTrouble.unreadable }
        let found = list.data.compactMap(version).sorted { $0.created > $1.created }.map(\.version)
        guard !found.isEmpty else { throw AssistantTrouble.modelGone }
        // The middle one of a family reads well and does not cost the most.
        let first = found.first { service == .openAI ? !$0.id.contains("-pro") : $0.id.contains("sonnet") } ?? found[0]
        return [first] + found.filter { $0 != first }
    }

    private struct ModelList: Decodable {
        struct Model: Decodable {
            let id: String
            let display_name: String?
            let name: String?
            let created: Double?
            let created_at: String?
        }

        let data: [Model]
    }

    private func version(_ model: ModelList.Model) -> (created: String, version: AssistantVersion)? {
        // Both ways of writing a time sort as text among themselves.
        let created = model.created_at ?? String(format: "%014.0f", model.created ?? 0)
        let name = model.display_name ?? model.name ?? model.id
        switch service {
        case .claude:
            return (created, .init(id: model.id, name: name, dialect: .messages))
        case .openAI:
            let others = ["audio", "realtime", "image", "transcribe", "tts", "search", "codex", "instruct", "chat", "live"]
            // The oldest ones cannot answer in a given form.
            guard model.id.hasPrefix("gpt-"), !model.id.hasPrefix("gpt-3"), model.id != "gpt-4", !model.id.hasPrefix("gpt-4-"),
                  !others.contains(where: model.id.contains), model.id.firstMatch(of: /-\d{4}(-\d\d-\d\d)?$/) == nil
            else { return nil }
            return (created, .init(id: model.id, name: name, dialect: .responses))
        case .gemini:
            return nil
        }
    }

    private struct GeminiList: Decodable {
        struct Model: Decodable {
            let name: String
            let displayName: String?
            let supportedGenerationMethods: [String]?
        }

        let models: [Model]?
        let nextPageToken: String?
    }

    /// ai.google.dev/api/models. The newest are on the last page.
    private func geminiVersions() async throws -> [AssistantVersion] {
        var found: [(number: Double, version: AssistantVersion)] = []
        var page: String?
        for _ in 0..<10 {
            var address = Self.gemini + "?pageSize=1000"
            if let page { address += "&pageToken=" + (page.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "") }
            let body = try await send(HTTPRequest(get: URL(string: address)!, headers: headers))
            guard let list = try? JSONDecoder().decode(GeminiList.self, from: body) else { throw AssistantTrouble.unreadable }
            for model in list.models ?? [] {
                let id = model.name.hasPrefix("models/") ? String(model.name.dropFirst("models/".count)) : model.name
                let others = ["image", "audio", "tts", "live", "embedding", "transcribe", "translate", "robotics", "computer", "latest", "exp", "research"]
                guard id.hasPrefix("gemini-"), model.supportedGenerationMethods?.contains("generateContent") == true,
                      !others.contains(where: id.contains), id.firstMatch(of: /-\d{3}$/) == nil
                else { continue }
                let number = id.firstMatch(of: /^gemini-(\d+(?:\.\d+)?)/).flatMap { Double($0.1) } ?? 0
                found.append((number, .init(id: id, name: model.displayName ?? id, dialect: .generate)))
            }
            page = list.nextPageToken
            if page?.isEmpty != false { break }
        }
        guard !found.isEmpty else { throw AssistantTrouble.modelGone }
        let sorted = found.sorted { ($0.number, $1.version.id) > ($1.number, $0.version.id) }.map(\.version)
        // Neither the dearest nor the smallest.
        let first = sorted.first { $0.id.hasSuffix("-neon") || $0.id.hasSuffix("-flash") } ?? sorted[0]
        return [first] + sorted.filter { $0 != first }
    }

    private static let gemini = "https://generativelanguage.googleapis.com/v1beta/models"

    // MARK: Asking

    /// Room to think and to answer.
    private static let most = 16_000

    public func answer(_ question: AssistantQuestion) async throws -> Data {
        guard let version, let schema = try? JSONSerialization.jsonObject(with: Data(question.schema.utf8)) else {
            throw AssistantTrouble.modelGone
        }
        var body: [String: Any] = [:]
        let path: String
        switch version.dialect {
        case .messages:
            path = "https://api.anthropic.com/v1/messages"
            body["model"] = version.id
            body["max_tokens"] = Self.most
            body["system"] = question.instructions
            body["messages"] = [["role": "user", "content": question.material]]
            body["output_config"] = ["format": ["type": "json_schema", "schema": schema] as [String: Any]]
        case .responses:
            path = "https://api.openai.com/v1/responses"
            body["model"] = version.id
            body["max_output_tokens"] = Self.most
            body["instructions"] = question.instructions
            body["input"] = question.material
            // It is not to be kept there for later.
            body["store"] = false
            body["text"] = ["format": ["type": "json_schema", "name": "answer", "strict": true, "schema": schema] as [String: Any]]
        case .generate:
            // ai.google.dev/api/generate-content
            path = "\(Self.gemini)/\(version.id):generateContent"
            body["systemInstruction"] = ["parts": [["text": question.instructions]]]
            body["contents"] = [["role": "user", "parts": [["text": question.material]]] as [String: Any]]
            body["generationConfig"] =
                ["maxOutputTokens": Self.most, "responseMimeType": "application/json", "responseJsonSchema": schema] as [String: Any]
        }
        var headers = headers
        headers["Content-Type"] = "application/json"
        let sent = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys, .withoutEscapingSlashes])
        let reply = try await send(HTTPRequest(post: URL(string: path)!, headers: headers, body: sent, patience: 600))
        let text = try version.dialect.text(in: reply)
        // Some wrap it in a code block or say a word first.
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end else {
            throw AssistantTrouble.unreadable
        }
        return Data(text[start...end].utf8)
    }

    private var headers: [String: String] {
        if service == .gemini { return ["x-goog-api-key": key, "Accept": "application/json"] }
        var headers = ["Authorization": "Bearer \(key)", "Accept": "application/json"]
        if service == .claude { headers["anthropic-version"] = "2026-10-21" }
        return headers
    }

    private func send(_ request: HTTPRequest) async throws -> Data {
        let response: HTTPResponse
        do {
            response = try await transport.send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AssistantTrouble.offline
        }
        guard response.status != 200 else { return response.body }
        // Only looked at to tell two reasons apart. It is not shown and not kept.
        let words = String(decoding: response.body.prefix(4_000), as: UTF8.self).lowercased()
        throw switch response.status {
        case 402: AssistantTrouble.noCredit
        case 400 where words.contains("credit balance"), 429 where words.contains("insufficient_quota"): AssistantTrouble.noCredit
        case 400 where words.contains("api key not valid") || words.contains("api_key_invalid"): AssistantTrouble.wrongKey
        case 400 where words.contains("token count") || words.contains("context") || words.contains("too long"), 413: AssistantTrouble.tooLong
        case 401: AssistantTrouble.wrongKey
        case 403, 404, 410: AssistantTrouble.modelGone
        case 408, 429, 500...: AssistantTrouble.busy
        default: AssistantTrouble.unreadable
        }
    }
}

private extension AssistantVersion.Dialect {
    struct Messages: Decodable {
        struct Block: Decodable { let type: String; let text: String? }
        let content: [Block]
        let stop_reason: String?
    }

    struct Responses: Decodable {
        struct Item: Decodable {
            struct Part: Decodable { let type: String; let text: String? }
            let content: [Part]?
        }
        struct Reason: Decodable { let reason: String? }
        let status: String?
        let output: [Item]
        let incomplete_details: Reason?
    }

    struct Generated: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct Part: Decodable { let text: String?; let thought: Bool? }
                let parts: [Part]?
            }
            let content: Content?
            let finishReason: String?
        }
        struct Feedback: Decodable { let blockReason: String? }
        let candidates: [Candidate]?
        let promptFeedback: Feedback?
    }

    /// An answer that was cut off is no answer.
    func text(in reply: Data) throws -> String {
        let decoder = JSONDecoder()
        switch self {
        case .messages:
            guard let found = try? decoder.decode(Messages.self, from: reply) else { throw AssistantTrouble.unreadable }
            switch found.stop_reason {
            case "end_turn", "stop_sequence": break
            case "refusal": throw AssistantTrouble.refused
            case "max_tokens", "model_context_window_exceeded": throw AssistantTrouble.tooLong
            default: throw AssistantTrouble.unreadable
            }
            return found.content.filter { $0.type == "text" }.compactMap(\.text).joined()
        case .responses:
            guard let found = try? decoder.decode(Responses.self, from: reply) else { throw AssistantTrouble.unreadable }
            let parts = found.output.flatMap { $0.content ?? [] }
            if parts.contains(where: { $0.type == "refusal" }) || found.incomplete_details?.reason == "content_filter" {
                throw AssistantTrouble.refused
            }
            guard found.status == "completed" else {
                throw found.status == "incomplete" ? AssistantTrouble.tooLong : .unreadable
            }
            return parts.filter { $0.type == "output_text" }.compactMap(\.text).joined()
        case .generate:
            guard let found = try? decoder.decode(Generated.self, from: reply) else { throw AssistantTrouble.unreadable }
            if found.promptFeedback?.blockReason != nil { throw AssistantTrouble.refused }
            guard let candidate = found.candidates?.first else { throw AssistantTrouble.unreadable }
            switch candidate.finishReason {
            case "STOP": break
            case "MAX_TOKENS": throw AssistantTrouble.tooLong
            case "SAFETY", "RECITATION", "BLOCKLIST", "PROHIBITED_CONTENT", "SPII", "LANGUAGE": throw AssistantTrouble.refused
            default: throw AssistantTrouble.unreadable
            }
            return (candidate.content?.parts ?? []).filter { $0.thought != true }.compactMap(\.text).joined()
        }
    }
}
