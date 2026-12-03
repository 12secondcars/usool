import Foundation

/// A stretch of time, start before end.
public struct AvoidSpan: Hashable, Sendable {
    public let start: Date
    public let end: Date

    /// Refused unless `start` is before `end`.
    init?(start: Date, end: Date) {
        guard start < end else { return nil }
        self.start = start
        self.end = end
    }

    private init(from start: Date, minutes: Int) {
        self.start = start
        self.end = start + TimeInterval(minutes * 60)
    }

    static func after(_ start: Date, minutes: Int) -> AvoidSpan {
        AvoidSpan(from: start, minutes: minutes)
    }

    static func before(_ end: Date, minutes: Int) -> AvoidSpan {
        AvoidSpan(from: end - TimeInterval(minutes * 60), minutes: minutes)
    }
}

/// The three times to avoid voluntary prayer, shown on the Prayer tab (PRD §6.10, PR-6).
public struct AvoidWindows: Hashable, Sendable {
    public let sunrise: AvoidSpan
    public let beforeNoon: AvoidSpan
    public let sunset: AvoidSpan
    /// `api` when the API sent them; `device` when they follow from the day's own times.
    public let source: PrayerTimeSource

    /// Minutes for windows the API did not send, matching the prototype's Toronto snapshot (sunrise 7:29 to
    /// 7:44, before noon 11:56 to 12:06, sunset 4:28 to 4:43). No reviewed source states these lengths and the
    /// islamicapi.com docs example differs, so they await confirmation; the API's own windows always win.
    static let minutesAfterSunrise = 15
    static let minutesBeforeZuhr = 10
    static let minutesBeforeMaghrib = 15

    /// The windows that follow from a day's sunrise, Zuhr and Maghrib (`source = device`).
    static func derived(sunrise: Date, zuhr: Date, maghrib: Date) -> AvoidWindows {
        AvoidWindows(
            sunrise: .after(sunrise, minutes: minutesAfterSunrise),
            beforeNoon: .before(zuhr, minutes: minutesBeforeZuhr),
            sunset: .before(maghrib, minutes: minutesBeforeMaghrib),
            source: .device
        )
    }
}

extension PrayerSchedule {
    /// The times to avoid voluntary prayer on a date, or nil when the schedule has no times for it.
    public func avoidWindows(for date: CivilDate) -> AvoidWindows? {
        day(for: date)?.avoid
    }
}
