import Foundation
import HTTPTypes
import OpenAPIRuntime

/// Carries the generated client's requests over `URLSession.data(for:)` (ADR 020 item 5).
///
/// Privacy: it adds no headers, no identifiers and no cookies, and it never logs a URL
/// (the query string holds the rounded area). The response body is read in full; every route
/// is a small JSON document, so there is no streaming.
struct URLSessionTransport: ClientTransport {
    /// Largest request or response body it will hold in memory. The server caps requests at 8 KB.
    static let maxBodyBytes = 1_048_576

    let session: URLSession

    func send(
        _ request: HTTPRequest,
        body: HTTPBody?,
        baseURL: URL,
        operationID: String
    ) async throws -> (HTTPResponse, HTTPBody?) {
        var urlRequest = try Self.urlRequest(for: request, baseURL: baseURL)
        if let body {
            urlRequest.httpBody = try await Data(collecting: body, upTo: Self.maxBodyBytes)
        }
        let (data, response) = try await session.data(for: urlRequest)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard data.count <= Self.maxBodyBytes else { throw URLError(.dataLengthExceedsMaximum) }
        var fields = HTTPFields()
        for case let (name as String, value as String) in http.allHeaderFields {
            if let fieldName = HTTPField.Name(name) { fields.append(HTTPField(name: fieldName, value: value)) }
        }
        let httpResponse = HTTPResponse(status: .init(code: http.statusCode), headerFields: fields)
        return (httpResponse, data.isEmpty ? nil : HTTPBody(data))
    }

    /// Joins the server URL and the generated request path (which already carries the query string).
    static func urlRequest(for request: HTTPRequest, baseURL: URL) throws -> URLRequest {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: true),
              let target = request.path
        else { throw URLError(.badURL) }
        let parts = target.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)
        let basePath = components.percentEncodedPath.hasSuffix("/")
            ? String(components.percentEncodedPath.dropLast())
            : components.percentEncodedPath
        components.percentEncodedPath = basePath + (parts.first.map(String.init) ?? "")
        components.percentEncodedQuery = parts.count > 1 ? String(parts[1]) : nil
        guard let url = components.url else { throw URLError(.badURL) }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.httpShouldHandleCookies = false
        for field in request.headerFields {
            urlRequest.addValue(field.value, forHTTPHeaderField: field.name.rawName)
        }
        return urlRequest
    }

    /// A session with no cookie jar, no URL cache and no credential store: nothing persists on disk.
    static func makeDefaultSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.urlCredentialStorage = nil
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }
}
