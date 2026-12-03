import Foundation
import OpenAPIRuntime

/// What can go wrong calling the Usool server. Carries no request URL, coordinates or
/// response text, so it is safe to log or pass to analytics as a case name.
public enum UsoolAPIError: Error, Equatable, Sendable {
    /// 429. Too many requests from this address. `retryAfter` is the `Retry-After` header in
    /// seconds, or nil when the server did not send one.
    case rateLimited(retryAfter: Int?)
    /// 502. The prayer-time source did not answer correctly. `retryAfter` as above.
    case upstreamUnavailable(retryAfter: Int?)
    /// 503. The server or its data is temporarily unavailable. `retryAfter` as above.
    case serviceUnavailable(retryAfter: Int?)
    /// 413. The request body was larger than the server accepts.
    case payloadTooLarge
    /// 422. The server rejected the request values.
    case invalidRequest
    /// Any other status the contract does not describe.
    case unexpectedStatus(Int)
    /// The device could not reach the server (offline, timeout, TLS). Holds the `URLError` code.
    case network(code: Int)
    /// The server answered but the body did not match the contract.
    case invalidResponse
}

/// Typed access to the seven Usool server routes (plus `/health/upstream`).
///
/// - Location: `prayerTimes` and `fasting` take an `AreaKey`, which rounds to 2 decimal places
///   on creation. The generated client that accepts raw coordinates is internal to this module.
/// - Privacy: it sends no identifiers, no custom headers and no cookies, holds no key or token,
///   and never logs a URL. The base URL is injected: production, staging, or the local
///   `mock_upstream` server for UI tests.
public actor UsoolAPIClient {
    private let client: Client

    /// - Parameters:
    ///   - baseURL: Server root, for example `https://api.example.org`. No secrets in it.
    ///   - session: Defaults to a session with no cookies, cache or credential store. Tests pass
    ///     one with a `URLProtocol` stub.
    public init(baseURL: URL, session: URLSession? = nil) {
        let transport = URLSessionTransport(session: session ?? URLSessionTransport.makeDefaultSession())
        self.client = Client(serverURL: baseURL, transport: transport)
    }

    // MARK: Routes

    public func health() async throws -> Components.Schemas.HealthResponse {
        try await perform {
            switch try await $0.health_health_get(.init()) {
            case .ok(let response): return try response.body.json
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    public func upstreamHealth() async throws -> Components.Schemas.UpstreamHealthResponse {
        try await perform {
            switch try await $0.health_upstream_health_upstream_get(.init()) {
            case .ok(let response): return try response.body.json
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            // The contract declares no Retry-After on this 503, so there is no value to carry.
            case .serviceUnavailable: throw UsoolAPIError.serviceUnavailable(retryAfter: nil)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    public func config() async throws -> Components.Schemas.ConfigResponse {
        try await perform {
            switch try await $0.config_config_get(.init()) {
            case .ok(let response): return try response.body.json
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .serviceUnavailable(let reply):
                throw UsoolAPIError.serviceUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    public func directory() async throws -> Components.Schemas.DirectoryResponse {
        try await perform {
            switch try await $0.directory_directory_get(.init()) {
            case .ok(let response): return try response.body.json
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .serviceUnavailable(let reply):
                throw UsoolAPIError.serviceUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    /// - Parameters:
    ///   - area: Already rounded to 2 decimal places by `AreaKey`.
    ///   - from: First local date as `yyyy-MM-dd`, derived by the caller from its injected calendar
    ///     and time zone. Callers should always send it: the server limits it to a window around
    ///     today (422 outside it) and otherwise falls back to its own clock, which can be a day
    ///     off from the device's.
    ///   - days: 1 to 30. Omit for the server default.
    ///   - method: Calculation method. Omit for the server default (2, ISNA).
    ///   - school: Standard or Hanafi ʿAsr. Omit for the server default.
    public func prayerTimes(
        area: AreaKey,
        from: String? = nil,
        days: Int? = nil,
        method: Int? = nil,
        school: Components.Schemas.School? = nil
    ) async throws -> Components.Schemas.PrayerTimesResponse {
        try await perform {
            let query = Operations.prayer_times_prayer_times_get.Input.Query(
                lat: area.latitude, lon: area.longitude, from: from, days: days, method: method, school: school
            )
            switch try await $0.prayer_times_prayer_times_get(.init(query: query)) {
            case .ok(let response): return try response.body.json
            case .unprocessableContent: throw UsoolAPIError.invalidRequest
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .badGateway(let reply):
                throw UsoolAPIError.upstreamUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .serviceUnavailable(let reply):
                throw UsoolAPIError.serviceUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    /// - Parameters:
    ///   - area: Already rounded to 2 decimal places by `AreaKey`.
    ///   - date: The device's civil date as `yyyy-MM-dd`, derived by the caller from its injected
    ///     calendar and time zone. Sent as given; the client never reads the system clock. The
    ///     response echoes it in `date`.
    ///   - method: Calculation method. Omit for the server default.
    public func fasting(
        area: AreaKey,
        date: String,
        method: Int? = nil
    ) async throws -> Components.Schemas.FastingResponse {
        try await perform {
            let query = Operations.fasting_fasting_get.Input.Query(
                lat: area.latitude, lon: area.longitude, method: method, date: date
            )
            switch try await $0.fasting_fasting_get(.init(query: query)) {
            case .ok(let response): return try response.body.json
            case .unprocessableContent: throw UsoolAPIError.invalidRequest
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .badGateway(let reply):
                throw UsoolAPIError.upstreamUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .serviceUnavailable(let reply):
                throw UsoolAPIError.serviceUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    /// - Parameter currency: A currency code such as `CAD`.
    public func nisab(currency: String) async throws -> Components.Schemas.NisabResponse {
        try await perform {
            switch try await $0.nisab_nisab_get(.init(query: .init(currency: currency))) {
            case .ok(let response): return try response.body.json
            case .unprocessableContent: throw UsoolAPIError.invalidRequest
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .badGateway(let reply):
                throw UsoolAPIError.upstreamUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .serviceUnavailable(let reply):
                throw UsoolAPIError.serviceUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    /// Sends a content report. Exactly these five fields; nothing identifies the sender.
    public func reportContent(
        lessonId: String,
        blockId: String,
        contentVersion: String,
        appVersion: String,
        message: String
    ) async throws -> Components.Schemas.ReportContentResponse {
        try await perform {
            let report = Components.Schemas.ReportContentRequest(
                appVersion: appVersion,
                blockId: blockId,
                contentVersion: contentVersion,
                lessonId: lessonId,
                message: message
            )
            switch try await $0.report_content_report_content_post(.init(body: .json(report))) {
            case .accepted(let accepted): return try accepted.body.json
            case .contentTooLarge: throw UsoolAPIError.payloadTooLarge
            case .unprocessableContent: throw UsoolAPIError.invalidRequest
            case .tooManyRequests(let reply):
                throw UsoolAPIError.rateLimited(retryAfter: reply.headers.Retry_hyphen_After)
            case .serviceUnavailable(let reply):
                throw UsoolAPIError.serviceUnavailable(retryAfter: reply.headers.Retry_hyphen_After)
            case .undocumented(let status, _): throw UsoolAPIError.unexpectedStatus(status)
            }
        }
    }

    // MARK: Error mapping

    private func perform<Result: Sendable>(_ call: (Client) async throws -> Result) async throws -> Result {
        do {
            return try await call(client)
        } catch let error as UsoolAPIError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw Self.map(error)
        }
    }

    /// Drops the runtime's `ClientError`, which holds the request and its query string, and keeps
    /// only a case name.
    private static func map(_ error: any Error) -> UsoolAPIError {
        let cause = (error as? ClientError)?.underlyingError ?? error
        if let urlError = cause as? URLError { return .network(code: urlError.code.rawValue) }
        return .invalidResponse
    }
}
