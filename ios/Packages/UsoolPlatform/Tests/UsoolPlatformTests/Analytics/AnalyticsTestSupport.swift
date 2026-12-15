import Foundation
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

    /// Fails to compile if `AnalyticsEvent` gains a case this file does not know about.
    static func marker(of event: AnalyticsEvent) -> String {
        switch event {
        case .appOpened: "appOpened"
        case .openingShown: "openingShown"
        case .welcomeStepCompleted: "welcomeStepCompleted"
        case .tourStepViewed: "tourStepViewed"
        case .tourSkipped: "tourSkipped"
        case .tourCompleted: "tourCompleted"
        case .permissionPrompted: "permissionPrompted"
        case .permissionResult: "permissionResult"
        case .lessonOpened: "lessonOpened"
        case .lessonCompleted: "lessonCompleted"
        case .checkinCompleted: "checkinCompleted"
        case .guideStepReached: "guideStepReached"
        case .guideCompleted: "guideCompleted"
        case .prayNowBridgeShown: "prayNowBridgeShown"
        case .prayNowAccepted: "prayNowAccepted"
        case .prayerMarked: "prayerMarked"
        case .qiblahAligned: "qiblahAligned"
        case .dhikrCompleted: "dhikrCompleted"
        case .heartStateSelected: "heartStateSelected"
        case .circleHandoff: "circleHandoff"
        }
    }
}

/// Hands out ids "id-1", "id-2", ... so a test can tell a rotated id from the old one.
final class SequentialIDs: @unchecked Sendable {
    private let lock = NSLock()
    private var next = 0

    func make() -> String {
        lock.lock()
        defer { lock.unlock() }
        next += 1
        return "id-\(next)"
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
        let configuration = AnalyticsConfiguration(projectToken: token, region: .eu)!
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
