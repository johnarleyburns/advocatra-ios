// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

public struct HTTPRequest: Equatable, Sendable {
    public enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
    }

    public var method: Method
    public var url: URL
    public var headers: [String: String]
    public var body: Data
    /// How many seconds to wait for an answer, if that is not the usual.
    public var patience: Double?

    public init(get url: URL, headers: [String: String] = [:]) {
        method = .get
        self.url = url
        self.headers = headers
        body = Data()
    }

    public init(post url: URL, headers: [String: String] = [:], body: Data = Data(), patience: Double? = nil) {
        method = .post
        self.url = url
        self.headers = headers
        self.body = body
        self.patience = patience
    }
}

public struct HTTPResponse: Equatable, Sendable {
    public var status: Int
    public var body: Data

    public init(status: Int, body: Data = Data()) {
        self.status = status
        self.body = body
    }
}

/// The adapter must not keep cookies, write a cache, or follow to another site.
///
/// Throws `CancellationError` when the caller gave up, and anything else when no
/// answer came: offline, timed out, or the connection was lost.
public protocol HTTPTransport: Sendable {
    func send(_ request: HTTPRequest) async throws -> HTTPResponse
}
