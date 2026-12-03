import Foundation

/// The user's reminder settings (PRD §7.2; Settings: Reminders per prayer, Quiet hours, ʿAsr school).
public struct NotificationPrefs: Hashable, Sendable {
    /// Prayers the user wants a reminder for. All five by default.
    public var enabled: Set<PrayerName>
    public var quietHours: QuietHours?
    /// Decides which ʿAsr is reminded: Hanafi ʿAsr for Hanafi users, the standard time for everyone else.
    public var school: SchoolOfLaw

    public init(
        enabled: Set<PrayerName> = Set(PrayerName.allCases),
        quietHours: QuietHours? = nil,
        school: SchoolOfLaw
    ) {
        self.enabled = enabled
        self.quietHours = quietHours
        self.school = school
    }
}

/// A daily stretch of local time with no reminders. It may cross midnight (22:00 to 05:00). The start minute
/// is quiet and the end minute is not; equal start and end means no quiet hours at all.
public struct QuietHours: Hashable, Sendable {
    public let start: ClockTime
    public let end: ClockTime

    public init(start: ClockTime, end: ClockTime) {
        self.start = start
        self.end = end
    }

    public func contains(_ clock: ClockTime) -> Bool {
        guard start != end else { return false }
        return start < end
            ? start <= clock && clock < end
            : start <= clock || clock < end
    }
}

/// One local reminder: "{Prayer} has begun · {time}" (Content Spec §7.6; the words are the UI's).
public struct PlannedNotification: Hashable, Sendable, Identifiable {
    /// The same for the same prayer, date and instant, so planning again with nothing changed changes nothing.
    public let id: String
    public let prayer: PrayerName
    /// The civil day the prayer belongs to.
    public let date: CivilDate
    public let fireAt: Date
    /// `fireAt` on the place's wall clock: Gregorian calendar and the place's time zone set, year to minute.
    public let fireComponents: DateComponents
}

/// The reminders to schedule (ARCHITECTURE §5.2). `UsoolPlatform`'s scheduler diffs this against what is
/// pending; this type never touches `UNUserNotificationCenter`.
public enum NotificationPlan {
    /// iOS keeps at most 64 pending local notifications; 12 days × 5 prayers = 60 leaves room (CLAUDE.md).
    public static let maxPending = 60

    /// The next reminders after `now`, in time order: prayers whose start is strictly after `now`, skipping
    /// prayers turned off and any time inside quiet hours (read in the schedule's zone), at most `maxPending`.
    /// With all five prayers on, 60 reminders is 12 days, so pass at least 12 days from today; with prayers off,
    /// any later days passed in are used up to 60. Each day's own times are used, so a daylight saving change in
    /// the window keeps every reminder at its local time (NT-5).
    public static func make(times: PrayerSchedule, prefs: NotificationPrefs, now: Date) -> [PlannedNotification] {
        let calendar = times.calendar
        let due = times.days
            .flatMap { $0.prayers(for: prefs.school) }
            .filter { prayer in
                prayer.time > now
                    && prefs.enabled.contains(prayer.name)
                    && prefs.quietHours?.contains(ClockTime.of(prayer.time, in: calendar)) != true
            }
            .sorted { $0.time < $1.time }
        return due.prefix(maxPending).map { prayer in
            PlannedNotification(
                id: "prayer.\(prayer.date).\(prayer.name.rawValue).\(Int(prayer.time.timeIntervalSince1970))",
                prayer: prayer.name,
                date: prayer.date,
                fireAt: prayer.time,
                fireComponents: CivilDate.wallClock(of: prayer.time, in: calendar)
            )
        }
    }
}
