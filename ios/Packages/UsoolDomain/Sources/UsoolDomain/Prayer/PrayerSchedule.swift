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
        func fill(_ date: CivilDate) -> PrayerDay? {
            if let standard = standard[date], let hanafi = hanafi[date],
               let day = PrayerDay(standard: standard, hanafi: hanafi, calendar: context.calendar) {
                return day
            }
            let zone = context.calendar.timeZone
            guard let times = device.times(on: date, at: context.place, in: zone, method: context.method) else {
                return nil
            }
            return PrayerDay(date: date, device: times, calendar: context.calendar)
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
