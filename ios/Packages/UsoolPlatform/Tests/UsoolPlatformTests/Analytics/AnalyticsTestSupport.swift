import Foundation
import Synchronization
import Testing
@testable import UsoolPlatform

/// One of every `AnalyticsEvent` case, built with legal values. The exhaustive switch in `marker(of:)` stops
/// compiling when a case is added, so this list cannot silently fall behind.
enum AnalyticsSamples {
    static let lesson = AnalyticsEvent.LessonRef("1.3")!

    static let all: [AnalyticsEvent] = [
        .appOpened(isFirstOpen: true),
        .openingShown(durationMilliseconds: 1_800),
        .welcomeStepCompleted(step: .two, startPoint: .months, intentionWritten: false),
        .tourStepViewed(step: 3, profile: .new),
        .tourSkipped(atStep: 4),
        .tourCompleted(atStep: 8),
        .permissionPrompted(.location),
        .permissionResult(.notifications, granted: true),
        .lessonOpened(lesson, isEssential: true, source: .today),
        .lessonCompleted(lesson, isEssential: false, source: .path),
        .checkinCompleted(lesson, score: 3, attempt: 1),
        .guideStepReached(.wudu, step: 5),
        .guideCompleted(.prayer),
        .prayNowBridgeShown(.asr),
        .prayNowAccepted(.fajr),
        .prayerMarked(.maghrib, minutesAfterStart: .under30),
        .qiblahAligned(source: .sensor),
        .dhikrCompleted(.salawat),
        .heartStateSelected(.ease),
        .circleHandoff(target: .masjid),
    ]

    /// The case's own name. The exhaustive switch in `group(of:)` stops compiling when a case is added without being
    /// listed there, which is the reminder to add a sample and a row to the SP-4 table.
    static func marker(of event: AnalyticsEvent) -> String {
        "\(group(of: event))/\(Mirror(reflecting: event).children.first?.label ?? "?")"
    }

    static func group(of event: AnalyticsEvent) -> Int {
        switch event {
        case .appOpened, .openingShown, .welcomeStepCompleted, .tourStepViewed, .tourSkipped, .tourCompleted:
            1
        case .permissionPrompted, .permissionResult, .lessonOpened, .lessonCompleted, .checkinCompleted:
            2
        case .guideStepReached, .guideCompleted, .prayNowBridgeShown, .prayNowAccepted, .prayerMarked:
            3
        case .qiblahAligned, .dhikrCompleted, .heartStateSelected, .circleHandoff:
            4
        }
    }
}

/// Hands out ids "id-1", "id-2", ... so a test can tell a rotated id from the old one.
final class SequentialIDs: Sendable {
    private let next = Mutex(0)

    func make() -> String {
        next.withLock { value in
            value += 1
            return "id-\(value)"
        }
    }
}

/// Counts each `send` the moment it begins and, inside the first one, runs the test's action (an opt-out, a reset)
/// before the send returns. The action runs exactly while that request is out, so the test needs neither a timer,
/// nor a count of `Task.yield()`s, nor a second task to wait on: it awaits `flush()` itself.
actor GatedRequestSender: RequestSending {
    private(set) var requests: [AnalyticsRequest] = []
    private(set) var attempts = 0
    private var whileFirstSendIsOut: (@MainActor @Sendable () -> Void)?

    func whileFirstSendIsOut(_ action: @escaping @MainActor @Sendable () -> Void) {
        whileFirstSendIsOut = action
    }

    func send(_ request: AnalyticsRequest) async {
        attempts += 1
        if attempts == 1, let action = whileFirstSendIsOut {
            await MainActor.run { action() }
        }
        requests.append(request)
    }
}

@MainActor
struct AnalyticsRig {
    let client: PostHogAnalyticsClient
    let sender: RecordingRequestSender
    let ids = SequentialIDs()

    init(token: String = "test-token", appVersion: String = "1.0.0") {
        let sender = RecordingRequestSender()
        let ids = self.ids
        let configuration = AnalyticsConfiguration(projectToken: token, region: .europe)!
        self.sender = sender
        client = PostHogAnalyticsClient(
            configuration: configuration,
            sender: sender,
            appVersion: appVersion,
            makeID: { ids.make() },
            now: { Date(timeIntervalSince1970: 1_796_000_000) }
        )
    }

    /// Every event of every request sent so far, decoded back from the bodies.
    func sentEvents() async throws -> [DecodedEvent] {
        try await sender.requests.flatMap { try DecodedBatch($0.body).events }
    }
}

struct DecodedEvent {
    let name: String
    let distinctID: String
    let properties: [String: Any]
    let timestamp: String
    let topLevelKeys: Set<String>
}

struct DecodedBatch {
    let apiKey: String
    let topLevelKeys: Set<String>
    let events: [DecodedEvent]

    init(_ body: Data) throws {
        let root = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        topLevelKeys = Set(root.keys)
        apiKey = try #require(root["api_key"] as? String)
        let batch = try #require(root["batch"] as? [[String: Any]])
        events = try batch.map { item in
            DecodedEvent(
                name: try #require(item["event"] as? String),
                distinctID: try #require(item["distinct_id"] as? String),
                properties: try #require(item["properties"] as? [String: Any]),
                timestamp: try #require(item["timestamp"] as? String),
                topLevelKeys: Set(item.keys)
            )
        }
    }
}
