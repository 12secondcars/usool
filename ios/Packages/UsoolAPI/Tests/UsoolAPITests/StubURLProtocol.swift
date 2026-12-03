import Foundation

/// A `URLProtocol` that answers from a stub registered per host, so tests running in
/// parallel never see each other's stubs. No test touches the network.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    struct Stub {
        var status: Int
        var headers: [String: String]
        var body: Data
    }

    struct Handle {
        let baseURL: URL
        let session: URLSession
        let host: String
    }

    nonisolated(unsafe) private static var stubs: [String: Stub] = [:]
    nonisolated(unsafe) private static var seen: [String: [URLRequest]] = [:]
    private static let lock = NSLock()

    /// Registers a stub for a fresh host and returns the base URL, a session that uses it and the host.
    static func make(
        status: Int,
        json: String,
        headers: [String: String] = [:]
    ) -> Handle {
        let host = "stub-\(UUID().uuidString.lowercased()).test"
        var merged = ["Content-Type": "application/json"]
        merged.merge(headers) { _, new in new }
        lock.withLock {
            stubs[host] = Stub(status: status, headers: merged, body: Data(json.utf8))
            seen[host] = []
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        return Handle(baseURL: URL(string: "https://\(host)")!, session: session, host: host)
    }

    static func requests(for host: String) -> [URLRequest] {
        lock.withLock { seen[host] ?? [] }
    }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let host = url.host else { return }
        let stub: Stub? = Self.lock.withLock {
            Self.seen[host, default: []].append(request)
            return Self.stubs[host]
        }
        guard let stub,
              let response = HTTPURLResponse(
                url: url, statusCode: stub.status, httpVersion: "HTTP/1.1", headerFields: stub.headers
              )
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: stub.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
