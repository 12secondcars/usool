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
    /// `fireAt` on the place's wall clock: Gregorian calendar and the place's time zone set, year to minute. For
    /// reading only: in the hour that repeats when clocks go back these name the first pass, so `UsoolPlatform`
    /// builds each trigger from `fireAt`, never from these.
    public let fireComponents: DateComponents
}

/// The reminders to schedule (ARCHITECTURE §5.2). `UsoolPlatform`'s scheduler diffs this against what is
/// pending; this type never touches `UNUserNotificationCenter`.
public enum NotificationPlan {
    /// iOS keeps at most 64 pending local notifications; 12 days × 5 prayers = 60 leaves room (CLAUDE.md).
    public static let maxPending = 60
    /// The rolling window ADR 007 and PRD §7.2 set: 12 days of each prayer, counted from that prayer's next start.
    public static let windowDays = 12

    /// Reminders for the next 12 starts of each enabled prayer after `now` (ADR 007 and PRD §7.2: 12 days × 5
    /// prayers), in time order. For each prayer these are its starts on the civil day of its next start and the
    /// 11 days after it, so there are 12 of each whatever the clocks or the sun do: a prayer that begins a little
    /// later each day still has 12 when the plan is rebuilt the moment it begins (its 12th start is then a little
    /// more than 12 × 24 hours ahead), and a daylight saving change neither adds one nor drops one.
    ///
    /// Strictly after `now`, so a prayer that has just begun is not reminded again. A prayer turned off has none.
    /// A start inside quiet hours (read in the schedule's zone) is skipped, not replaced by a 13th, and a date with
    /// no times (`PrayerSchedule.unavailable`) leaves one fewer of each: fewer reminders, never ones further ahead.
    /// So at most 60 (`maxPending`). Pass a schedule covering today to today + 12 (the 30-day cache window does);
    /// `PrayerSchedule.build` adds last night's ʿIshaʾ when it falls after midnight, so its reminder is kept.
    /// Each day's own times are used, so a daylight saving change in the window keeps every reminder at its local
    /// time (NT-5).
    public static func make(times: PrayerSchedule, prefs: NotificationPrefs, now: Date) -> [PlannedNotification] {
        let calendar = times.calendar
        let upcoming = times.days
            .flatMap { $0.prayers(for: prefs.school) }
            .filter { $0.time > now && prefs.enabled.contains($0.name) }
            .sorted { $0.time < $1.time }
        // The first start met for each prayer is its next one; its 12 days run from that start's civil day.
        var windowEnd: [PrayerName: CivilDate] = [:]
        var due: [ScheduledPrayer] = []
        for prayer in upcoming {
            let end = windowEnd[prayer.name] ?? prayer.date.adding(days: windowDays)
            windowEnd[prayer.name] = end
            if prayer.date < end, prefs.quietHours?.contains(ClockTime.of(prayer.time, in: calendar)) != true {
                due.append(prayer)
            }
        }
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
