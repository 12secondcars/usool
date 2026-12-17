import Foundation

/// Where PostHog's project is hosted. Josh picks the region when he creates the project (H-11, H-41 (4)); there is
/// no default here.
public enum AnalyticsRegion: Hashable, Sendable {
    case europe
    case unitedStates

    /// PostHog's ingestion host for the region (https://posthog.com/docs/api/capture, read 15 Dec 2026).
    var hostName: String {
        switch self {
        case .europe: "eu.i.posthog.com"
        case .unitedStates: "us.i.posthog.com"
        }
    }
}

/// The two values a build supplies. Without a project token there is no configuration, and the factory gives a
/// client that never sends (ADR 026 §3.3). The token is a public client key, but it is still never logged:
/// `CustomStringConvertible` hides it.
public struct AnalyticsConfiguration: Sendable, CustomStringConvertible {
    let projectToken: String
    let region: AnalyticsRegion
    /// PostHog's batch route, `POST /batch/` (https://posthog.com/docs/api/capture, read 15 Dec 2026).
    let batchURL: URL

    /// Nil when the token is missing or blank.
    public init?(projectToken: String?, region: AnalyticsRegion) {
        guard let token = projectToken?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty,
              let url = URL(string: "https://\(region.hostName)/batch/") else {
            return nil
        }
        self.projectToken = token
        self.region = region
        batchURL = url
    }

    public var description: String { "AnalyticsConfiguration(region: \(region))" }
}

/// One POST: where, and the JSON body. No headers beyond the content type, which the sender sets; no cookies, no
/// credentials (ADR 026 §3.1, "Transport").
public struct AnalyticsRequest: Sendable, Equatable {
    public let url: URL
    public let body: Data
}

/// The seam between the client and the network. **No live sender exists yet**: the transport waits for Josh's
/// answers (H-41). When it is built it is an ephemeral `URLSession` with no cache, cookies or credentials, owned
/// by an `actor`.
public protocol RequestSending: Sendable {
    func send(_ request: AnalyticsRequest) async throws
}

/// Keeps every request it is given instead of sending it, for tests in this package and in `UsoolFeatures`.
public actor RecordingRequestSender: RequestSending {
    public struct Refused: Error {}

    public private(set) var requests: [AnalyticsRequest] = []
    public private(set) var attempts = 0
    private let failing: Bool

    public init(failing: Bool = false) {
        self.failing = failing
    }

    public func send(_ request: AnalyticsRequest) async throws {
        attempts += 1
        if failing { throw Refused() }
        requests.append(request)
    }
}
