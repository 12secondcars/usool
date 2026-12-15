import Foundation

/// Our own client for PostHog's capture API (ADR 026 §3.1, Option A): no PostHog SDK. It builds batch payloads and
/// hands them to a `RequestSending`; it makes no network call itself.
///
/// What it does, and only this:
/// - Starts opted out. Until `setConsent(.optedIn)` no id exists, `track` drops events, and nothing is queued or
///   sent. Opting out deletes the queue and the id at once.
/// - Each event carries its own typed properties and three fixed values: a random anonymous `distinct_id`,
///   `$process_person_profile: false` and `$geoip_disable: true`. There is no identify, alias, group or register.
/// - Keeps at most 100 events in memory (the oldest go first) and sends them in batches of at most 20: when 20 are
///   waiting, and on `flush()`. Nothing is written to disk. A request that fails is dropped, not retried, and a
///   failed send also drops the rest of that flush: the batches after it are not tried.
/// - Opting out or resetting the id during a flush stops the batches not yet handed to the sender. A request already
///   handed to the sender cannot be recalled: it may still go out, under the old id, after the call returns.
@MainActor
public final class PostHogAnalyticsClient: AnalyticsClient, AnalyticsFlushing {
    static let batchSize = 20
    static let queueLimit = 100

    private struct Queued {
        let event: WireEvent
        let date: Date
    }

    public private(set) var consent: AnalyticsConsent = .optedOut
    /// The id in use, or nil while opted out. Exposed for tests and the settings screen's "reset" confirmation.
    private(set) var currentAnonymousID: String?
    var queuedEventCount: Int { queue.count }

    private let configuration: AnalyticsConfiguration
    private let sender: any RequestSending
    private let appVersion: String
    private let makeID: @Sendable () -> String
    private let now: @Sendable () -> Date
    private var queue: [Queued] = []
    /// Bumped on opt-out and reset, so a send already under way stops before its next batch (tests:
    /// `optOutDuringFlush`, `resetDuringFlush`).
    private var generation = 0
    private var flushScheduled = false

    public init(
        configuration: AnalyticsConfiguration,
        sender: any RequestSending,
        appVersion: String,
        makeID: @escaping @Sendable () -> String = { UUID().uuidString },
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.configuration = configuration
        self.sender = sender
        self.appVersion = Self.sanitised(version: appVersion)
        self.makeID = makeID
        self.now = now
    }

    public func setConsent(_ newConsent: AnalyticsConsent) {
        guard newConsent != consent else { return }
        consent = newConsent
        generation += 1
        queue = []
        currentAnonymousID = newConsent == .optedIn ? makeID() : nil
    }

    public func track(_ event: AnalyticsEvent) {
        guard consent == .optedIn, let wire = event.wire(appVersion: appVersion) else { return }
        queue.append(Queued(event: wire, date: now()))
        if queue.count > Self.queueLimit {
            queue.removeFirst(queue.count - Self.queueLimit)
        }
        if queue.count >= Self.batchSize, !flushScheduled {
            flushScheduled = true
            Task { [weak self] in
                self?.flushScheduled = false
                await self?.flush()
            }
        }
    }

    public func resetAnonymousID() {
        generation += 1
        queue = []
        guard consent == .optedIn else { return }
        currentAnonymousID = makeID()
    }

    public func flush() async {
        guard consent == .optedIn, let id = currentAnonymousID, !queue.isEmpty else { return }
        let waiting = queue
        queue = []
        let startedIn = generation
        var index = 0
        while index < waiting.count {
            guard generation == startedIn else { return }
            let chunk = Array(waiting[index..<min(index + Self.batchSize, waiting.count)])
            index += Self.batchSize
            guard let request = makeRequest(chunk, id: id) else { return }
            do {
                try await sender.send(request)
            } catch {
                return
            }
        }
    }

    private func makeRequest(_ events: [Queued], id: String) -> AnalyticsRequest? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let items = events.map { queued in
            var properties = queued.event.properties
            properties["$process_person_profile"] = .bool(false)
            properties["$geoip_disable"] = .bool(true)
            return BatchItem(
                event: queued.event.name,
                distinctID: id,
                properties: properties,
                timestamp: formatter.string(from: queued.date)
            )
        }
        let body = BatchBody(apiKey: configuration.projectToken, historicalMigration: false, batch: items)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(body) else { return nil }
        return AnalyticsRequest(url: configuration.batchURL, body: data)
    }

    /// The bundle's version is one to four groups of one to four digits (`1.0.0`); anything else is
    /// replaced, so this field cannot carry text.
    private static func sanitised(version: String) -> String {
        version.wholeMatch(of: /[0-9]{1,4}(\.[0-9]{1,4}){0,3}/) == nil ? "unknown" : version
    }
}

private struct BatchBody: Encodable {
    let apiKey: String
    let historicalMigration: Bool
    let batch: [BatchItem]

    enum CodingKeys: String, CodingKey {
        case apiKey = "api_key"
        case historicalMigration = "historical_migration"
        case batch
    }
}

private struct BatchItem: Encodable {
    let event: String
    let distinctID: String
    let properties: [String: WireValue]
    let timestamp: String

    enum CodingKeys: String, CodingKey {
        case event
        case distinctID = "distinct_id"
        case properties
        case timestamp
    }
}
