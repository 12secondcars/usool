import Foundation

/// A property value on the wire: a flag, a number or a word from a closed list. Internal: no caller builds one.
enum WireValue: Equatable, Sendable, Encodable {
    case bool(Bool)
    case int(Int)
    case string(String)

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .bool(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        }
    }
}

/// An event's name and its own properties, before the client adds the fixed ones.
struct WireEvent: Equatable, Sendable {
    let name: String
    let properties: [String: WireValue]
}

extension AnalyticsEvent {
    /// Sanity bounds for the integers. 1 to 8 and the guide steps come from docs/10 §6, PRD §6.7 and §6.8 (wudu 9,
    /// prayer 12). The others are not in the docs: they only keep a stray huge number off the wire. An event outside
    /// its range is dropped, not clamped.
    private static let tourSteps = 1...8
    private static let wuduSteps = 1...9
    private static let prayerSteps = 1...12
    private static let durationMilliseconds = 0...3_600_000
    private static let scoreRange = 0...1_000
    private static let attemptRange = 1...1_000

    /// The wire form, or nil when an integer is outside its documented range.
    /// `appVersion` is added to `app_opened` only.
    ///
    /// The top-level switch has no `default`, so a new case does not compile until it is put in a group.
    func wire(appVersion: String) -> WireEvent? {
        switch self {
        case .appOpened, .openingShown, .welcomeStepCompleted:
            openingWire(appVersion: appVersion)
        case .tourStepViewed, .tourSkipped, .tourCompleted:
            tourWire()
        case .permissionPrompted, .permissionResult, .lessonOpened, .lessonCompleted:
            permissionAndLessonWire()
        case .checkinCompleted, .guideStepReached, .guideCompleted, .prayNowBridgeShown, .prayNowAccepted:
            checkinAndGuideWire()
        case .prayerMarked, .qiblahAligned, .dhikrCompleted, .heartStateSelected, .circleHandoff:
            habitWire()
        }
    }

    private func openingWire(appVersion: String) -> WireEvent? {
        switch self {
        case .appOpened(let isFirstOpen):
            return WireEvent(name: "app_opened", properties: [
                "is_first_open": .bool(isFirstOpen), "app_version": .string(appVersion),
            ])
        case .openingShown(let duration):
            guard Self.durationMilliseconds.contains(duration) else { return nil }
            return WireEvent(name: "opening_shown", properties: ["duration_ms": .int(duration)])
        case .welcomeStepCompleted(let step, let startPoint, let intentionWritten):
            return WireEvent(name: "welcome_step_completed", properties: [
                "step": .int(step.rawValue), "start_point": .string(startPoint.rawValue),
                "intention_written": .bool(intentionWritten),
            ])
        default:
            return nil
        }
    }

    private func tourWire() -> WireEvent? {
        switch self {
        case .tourStepViewed(let step, let profile):
            guard Self.tourSteps.contains(step) else { return nil }
            return WireEvent(name: "tour_step_viewed", properties: [
                "step": .int(step), "profile": .string(profile.rawValue),
            ])
        case .tourSkipped(let step):
            guard Self.tourSteps.contains(step) else { return nil }
            return WireEvent(name: "tour_skipped", properties: ["at_step": .int(step)])
        case .tourCompleted(let step):
            guard Self.tourSteps.contains(step) else { return nil }
            return WireEvent(name: "tour_completed", properties: ["at_step": .int(step)])
        default:
            return nil
        }
    }

    private func permissionAndLessonWire() -> WireEvent? {
        switch self {
        case .permissionPrompted(let kind):
            return WireEvent(name: "permission_prompted", properties: ["type": .string(kind.rawValue)])
        case .permissionResult(let kind, let granted):
            return WireEvent(name: "permission_result", properties: [
                "type": .string(kind.rawValue), "granted": .bool(granted),
            ])
        case .lessonOpened(let lesson, let isEssential, let source):
            return Self.lessonEvent("lesson_opened", lesson, isEssential, source)
        case .lessonCompleted(let lesson, let isEssential, let source):
            return Self.lessonEvent("lesson_completed", lesson, isEssential, source)
        default:
            return nil
        }
    }

    private func checkinAndGuideWire() -> WireEvent? {
        switch self {
        case .checkinCompleted(let lesson, let score, let attempt):
            guard Self.scoreRange.contains(score), Self.attemptRange.contains(attempt) else { return nil }
            return WireEvent(name: "checkin_completed", properties: [
                "lesson_id": .string(lesson.id), "score": .int(score), "attempt": .int(attempt),
            ])
        case .guideStepReached(let guide, let step):
            let range = guide == .wudu ? Self.wuduSteps : Self.prayerSteps
            guard range.contains(step) else { return nil }
            return WireEvent(name: "guide_step_reached", properties: [
                "guide": .string(guide.rawValue), "step": .int(step),
            ])
        case .guideCompleted(let guide):
            return WireEvent(name: "guide_completed", properties: ["guide": .string(guide.rawValue)])
        case .prayNowBridgeShown(let prayer):
            return WireEvent(name: "pray_now_bridge_shown", properties: ["prayer": .string(prayer.rawValue)])
        case .prayNowAccepted(let prayer):
            return WireEvent(name: "pray_now_accepted", properties: ["prayer": .string(prayer.rawValue)])
        default:
            return nil
        }
    }

    private func habitWire() -> WireEvent? {
        switch self {
        case .prayerMarked(let prayer, let minutes):
            return WireEvent(name: "prayer_marked", properties: [
                "prayer": .string(prayer.rawValue), "minutes_after_start": .string(minutes.rawValue),
            ])
        case .qiblahAligned(let source):
            return WireEvent(name: "qiblah_aligned", properties: ["source": .string(source.rawValue)])
        case .dhikrCompleted(let kind):
            return WireEvent(name: "dhikr_completed", properties: ["kind": .string(kind.rawValue)])
        case .heartStateSelected(let state):
            return WireEvent(name: "heart_state_selected", properties: ["state": .string(state.rawValue)])
        case .circleHandoff(let target):
            return WireEvent(name: "circle_handoff", properties: ["target_type": .string(target.rawValue)])
        default:
            return nil
        }
    }

    private static func lessonEvent(
        _ name: String, _ lesson: LessonRef, _ isEssential: Bool, _ source: LessonSource
    ) -> WireEvent {
        WireEvent(name: name, properties: [
            "lesson_id": .string(lesson.id), "is_essential": .bool(isEssential), "source": .string(source.rawValue),
        ])
    }
}
