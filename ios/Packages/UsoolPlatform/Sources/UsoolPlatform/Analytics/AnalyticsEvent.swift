import Foundation

/// Every event in 10 Onboarding §6 with exactly its properties, as typed values (ADR 008, ADR 026 §6). A caller can
/// build an event only from numbers, flags, closed enums and a validated lesson id: there is no case that takes a
/// `String`, so intention text, reflection notes, quiz answers and coordinates cannot be sent by accident
/// (CLAUDE.md rule 2). The wire names and keys are in `AnalyticsEvent+Wire.swift`.
///
/// `school` is not on `welcomeStepCompleted`: H-41 (6) and `docs/privacy.md` §4.1 say to leave it out until Josh
/// decides. `app_version` is added by the client from the bundle, never by a caller.
public enum AnalyticsEvent: Hashable, Sendable {
    case appOpened(isFirstOpen: Bool)
    case openingShown(durationMilliseconds: Int)
    case welcomeStepCompleted(step: WelcomeStep, startPoint: StartPoint, intentionWritten: Bool)
    /// `step` 1 to 8.
    case tourStepViewed(step: Int, profile: StartPoint)
    /// `atStep` 1 to 8.
    case tourSkipped(atStep: Int)
    /// `atStep` 1 to 8.
    case tourCompleted(atStep: Int)
    case permissionPrompted(PermissionKind)
    case permissionResult(PermissionKind, granted: Bool)
    case lessonOpened(LessonRef, isEssential: Bool, source: LessonSource)
    case lessonCompleted(LessonRef, isEssential: Bool, source: LessonSource)
    /// The score and attempt number only; never the answers.
    case checkinCompleted(LessonRef, score: Int, attempt: Int)
    /// Wudu steps 1 to 9, prayer steps 1 to 12.
    case guideStepReached(Guide, step: Int)
    case guideCompleted(Guide)
    case prayNowBridgeShown(Prayer)
    case prayNowAccepted(Prayer)
    case prayerMarked(Prayer, minutesAfterStart: MinutesAfterStart)
    case qiblahAligned(source: QiblahSource)
    case dhikrCompleted(DhikrKind)
    case heartStateSelected(HeartState)
    case circleHandoff(target: CircleTarget)

    public enum WelcomeStep: Int, CaseIterable, Sendable { case one = 1, two, three }
    public enum StartPoint: String, CaseIterable, Sendable { case new, months, refresh }
    public enum PermissionKind: String, CaseIterable, Sendable { case location, notifications, faceID = "face_id" }
    public enum LessonSource: String, CaseIterable, Sendable { case today, path, tour, link }
    public enum Guide: String, CaseIterable, Sendable { case wudu, prayer }
    public enum Prayer: String, CaseIterable, Sendable { case fajr, zuhr, asr, maghrib, isha }
    public enum QiblahSource: String, CaseIterable, Sendable { case sensor, manual }
    public enum DhikrKind: String, CaseIterable, Sendable { case salawat }
    public enum HeartState: String, CaseIterable, Sendable { case obey, slip, ease, hardship }
    public enum CircleTarget: String, CaseIterable, Sendable { case masjid, circle }

    /// **Proposed buckets, not in docs/10 §6: H-41 (5) is open with Josh.** Whole minutes after the prayer's start.
    public enum MinutesAfterStart: String, CaseIterable, Sendable {
        case under15 = "0-14"
        case under30 = "15-29"
        case under60 = "30-59"
        case under120 = "60-119"
        case later = "120+"

        /// The bucket for a number of minutes; a negative number (a prayer marked early) counts as the first bucket.
        public init(minutes: Int) {
            switch minutes {
            case ..<15: self = .under15
            case 15..<30: self = .under30
            case 30..<60: self = .under60
            case 60..<120: self = .under120
            default: self = .later
            }
        }
    }

    /// A lesson id in the pack's shape, `^[0-9]{1,2}\.[0-9]{1,2}$` (the shape `content_reports` accepts,
    /// `docs/privacy.md` §1.2), so `lesson_id` cannot carry text. ASCII digits only.
    public struct LessonRef: Hashable, Sendable {
        public let id: String

        public init?(_ id: String) {
            let parts = id.split(separator: ".", omittingEmptySubsequences: false)
            let isDigit: (UInt8) -> Bool = { (0x30...0x39).contains($0) }
            guard parts.count == 2,
                  parts.allSatisfy({ (1...2).contains($0.utf8.count) && $0.utf8.allSatisfy(isDigit) })
            else { return nil }
            self.id = id
        }
    }
}
