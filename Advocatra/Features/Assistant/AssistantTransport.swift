// SPDX-License-Identifier: AGPL-3.0-only
//
// The only networking code in the app (owner, 2026-12-26). It reaches the assistant
// whose key the owner put in, and refuses every other address. `check-offline.sh`
// keeps such code out of every other file.
import AdvocatraCore
import Foundation

/// Keeps no cookies, no cache and no credentials.
final class AssistantTransport: NSObject, HTTPTransport, URLSessionTaskDelegate {
    private let session: URLSession

    override init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.urlCredentialStorage = nil
        configuration.tlsMinimumSupportedProtocolVersion = .TLSv12
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 600
        session = URLSession(configuration: configuration)
        super.init()
    }

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        guard AssistantService.reaches(request.url) else { throw URLError(.unsupportedURL) }
        var sent = URLRequest(url: request.url)
        sent.httpMethod = request.method.rawValue
        if let patience = request.patience { sent.timeoutInterval = patience }
        if request.method == .post { sent.httpBody = request.body }
        for (name, value) in request.headers { sent.setValue(value, forHTTPHeaderField: name) }
        do {
            let (body, response) = try await session.data(for: sent, delegate: self)
            guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            return HTTPResponse(status: response.statusCode, body: body)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        }
    }

    /// Nothing here has a reason to be sent on to another address.
    func urlSession(
        _: URLSession, task _: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse, newRequest _: URLRequest
    ) async -> URLRequest? {
        nil
    }
}
