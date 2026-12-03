import Foundation

/// The five daily prayers, in the order of the day.
/// Raw values are what `PrayerLogEntry` and `NotificationSchedule` store.
public enum PrayerName: String, CaseIterable, Sendable {
    case fajr, zuhr, asr, maghrib, isha
}

/// The user's school of law, as `Profile.school` stores it. `unsure` follows the standard ʿAsr.
public enum SchoolOfLaw: String, CaseIterable, Sendable {
    case hanafi, maliki, shafii, hanbali, unsure

    /// Hanafi users see Hanafi ʿAsr as the main time; everyone else sees the standard time (PRD §5.4).
    public var asrMethod: AsrMethod {
        self == .hanafi ? .hanafi : .standard
    }
}

/// How the start of ʿAsr is reckoned: one shadow-length (standard) or two (Hanafi).
/// Raw values are the API's `school` parameter and `PrayerTimesCache.school`.
public enum AsrMethod: Int, CaseIterable, Sendable {
    case standard = 1
    case hanafi = 2
}

/// Where a day's times came from. Raw values are what `PrayerTimesCache.source` stores.
public enum PrayerTimeSource: String, Sendable {
    case api, device
}
