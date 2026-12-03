import Foundation

/// The clock, calendar and time zone a repository reads "today" from. Injected so tests can pin them.
public struct LocalClock: Sendable {
    public let now: @Sendable () -> Date
    public let calendar: Calendar
    public let timeZone: TimeZone

    public init(now: @escaping @Sendable () -> Date, calendar: Calendar, timeZone: TimeZone) {
        self.now = now
        self.calendar = calendar
        self.timeZone = timeZone
    }

    /// The device's current calendar and time zone with the real clock.
    public static var live: LocalClock {
        LocalClock(now: { Date() }, calendar: .current, timeZone: .current)
    }

    /// Today's local civil date, `YYYY-MM-DD`.
    public var todayKey: String {
        LocalDay.key(for: now(), calendar: calendar, timeZone: timeZone)
    }
}

/// Local civil dates. Prayer ticks and the dhikr counter are keyed by these, so they reset at
/// local midnight and not at Maghrib.
public enum LocalDay {
    public static func key(for date: Date, calendar: Calendar, timeZone: TimeZone) -> String {
        var local = calendar
        local.timeZone = timeZone
        let parts = local.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// The five obligatory prayers, as stored in `PrayerLogEntry.prayer` and `NotificationSchedule.prayer`.
public enum LoggedPrayer: String, Sendable, Codable, CaseIterable, Hashable {
    case fajr, zuhr, asr, maghrib, isha
}

public enum LessonStatus: String, Sendable, Codable {
    case notStarted, inProgress, completed
}

public enum HeartState: String, Sendable, Codable {
    case obey, slip, ease, hardship
}
