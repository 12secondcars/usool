import Foundation

/// Consecutive days of prayer times for one place, in that place's time zone.
public struct PrayerSchedule: Hashable, Sendable {
    /// In date order, one per date. From `build`: each requested date that has times, and the day before a run of
    /// requested dates when one of its prayers begins after its own midnight (see `build`). Today's list is
    /// `day(for:)`, not `days.first`.
    public let days: [PrayerDay]
    /// Requested dates with no times from the API or the device: the sun does not rise or set there that day, or
    /// the device's answer was not for that date on the place's clock.
    public let unavailable: [CivilDate]
    /// Gregorian, in the place's time zone: it decides which civil day an instant belongs to.
    public let calendar: Calendar

    public init(days: [PrayerDay], calendar: Calendar, unavailable: [CivilDate] = []) {
        var seen = Set<CivilDate>()
        self.days = days.sorted { $0.date < $1.date }.filter { seen.insert($0.date).inserted }
        self.unavailable = Array(Set(unavailable)).sorted()
        self.calendar = calendar
    }

    /// The API's times where it has a sensible day for both ʿAsr schools; the device's for every other date,
    /// marked `source = device` (ARCHITECTURE §5.1, PR-9). A date neither can fill is listed in `unavailable`.
    ///
    /// Where the API's sunrise, Zuhr and Maghrib are all a whole hour off the device's (`WholeHourShift`, H-36),
    /// the API wrote that day's clocks in another offset, so the day is the device's (`source = device`, with its
    /// high-latitude note and the avoid windows that follow from its times) and keeps the API's Hijri date for the
    /// civil date, which the clock does not change. If the device has no day for that date, the API's is kept.
    ///
    /// The day before each run of `dates` is filled the same way, from the API when `api` has it, and kept when
    /// one of its prayers begins after its own midnight (ʿIshaʾ at 00:22 in Anchorage, Maghrib at 00:04 in
    /// Reykjavik, in June). So a window that starts today still holds last night's prayer that has not begun
    /// (PR-4), and callers pass [today … today+29] as before. That day is never listed in `unavailable`.
    public static func build(
        api: APIPrayerTimes,
        device: some DeviceCalculator,
        dates: [CivilDate],
        context: PrayerContext
    ) -> PrayerSchedule {
        let standard = Dictionary(api.standard.map { ($0.date, $0) }) { first, _ in first }
        let hanafi = Dictionary(api.hanafi.map { ($0.date, $0) }) { first, _ in first }
        let calendar = context.calendar
        func fill(_ date: CivilDate) -> PrayerDay? {
            let fromAPI = standard[date].flatMap { schoolOne in
                hanafi[date].flatMap { PrayerDay(standard: schoolOne, hanafi: $0, calendar: calendar) }
            }
            let times = device.times(on: date, at: context.place, in: calendar.timeZone, method: context.method)
            let fromDevice = times.flatMap {
                PrayerDay(date: date, device: $0, calendar: calendar, hijri: fromAPI?.hijri)
            }
            guard let fromAPI else { return fromDevice }
            guard let fromDevice, WholeHourShift.separates(api: fromAPI, device: fromDevice) else { return fromAPI }
            return fromDevice
        }
        let requested = Set(dates)
        var days: [PrayerDay] = []
        var unavailable: [CivilDate] = []
        for date in requested.sorted() {
            if let day = fill(date) {
                days.append(day)
            } else {
                unavailable.append(date)
            }
        }
        for eve in Set(requested.map { $0.adding(days: -1) }).subtracting(requested) {
            if let day = fill(eve), day.runsPastMidnight(in: context.calendar) {
                days.append(day)
            }
        }
        return PrayerSchedule(days: days, calendar: context.calendar, unavailable: unavailable)
    }

    public func day(for date: CivilDate) -> PrayerDay? {
        days.first { $0.date == date }
    }

    /// The prayer with the earliest start strictly after `now` (PRD §5.4), from every day held, so last night's
    /// ʿIshaʾ after midnight is next until it begins. A prayer whose time has begun is current, not next; after
    /// ʿIshaʾ that is tomorrow's Fajr. Where a night's ʿIshaʾ comes after the next Fajr (Umm al-Qura near 65°,
    /// H-04), whichever starts first is next. Nil when the schedule has nothing later.
    public func next(after now: Date, school: SchoolOfLaw) -> ScheduledPrayer? {
        days.flatMap { $0.prayers(for: school) }
            .filter { $0.time > now }
            .min { $0.time < $1.time }
    }

    /// The prayer of today (the civil day containing `now`) whose time is in progress, for the "pray now" bridge
    /// (10 Onboarding §3.1). Fajr runs until sunrise; Zuhr, ʿAsr (the school's) and Maghrib until the next prayer
    /// begins; ʿIshaʾ until local midnight, when the ticks move to the new day, so nothing is offered after midnight.
    /// Nil between sunrise and Zuhr, before Fajr, and when the day is not in the schedule.
    public func inProgress(at now: Date, school: SchoolOfLaw) -> ScheduledPrayer? {
        guard let day = day(for: CivilDate.containing(now, in: calendar)) else { return nil }
        let prayers = day.prayers(for: school)
        // Each prayer's time ends where the next begins; Fajr's at sunrise, ʿIshaʾ's at midnight (the day's end).
        let ends: [Date?] = [day.sunrise] + prayers.dropFirst(2).map(\.time) + [nil]
        return zip(prayers, ends).first { prayer, end in
            prayer.time <= now && end.map { now < $0 } ?? true
        }?.0
    }
}

private extension PrayerDay {
    /// Whether a prayer of this day begins after its own midnight. ʿIshaʾ is always the day's last prayer.
    func runsPastMidnight(in calendar: Calendar) -> Bool {
        CivilDate.containing(isha, in: calendar) > date
    }
}

extension CivilDate {
    /// `days` consecutive calendar days starting at `start` (the 30-day cache window, the 12-day reminder window).
    public static func window(from start: CivilDate, days: Int) -> [CivilDate] {
        (0..<max(days, 0)).map { start.adding(days: $0) }
    }
}
