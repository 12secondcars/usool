import Foundation

/// Consecutive days of prayer times for one place, in that place's time zone.
public struct PrayerSchedule: Hashable, Sendable {
    /// In date order, one per date.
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
    public static func build(
        api: APIPrayerTimes,
        device: some DeviceCalculator,
        dates: [CivilDate],
        context: PrayerContext
    ) -> PrayerSchedule {
        let standard = Dictionary(api.standard.map { ($0.date, $0) }) { first, _ in first }
        let hanafi = Dictionary(api.hanafi.map { ($0.date, $0) }) { first, _ in first }
        var days: [PrayerDay] = []
        var unavailable: [CivilDate] = []
        for date in Set(dates).sorted() {
            if let standard = standard[date], let hanafi = hanafi[date],
               let day = PrayerDay(standard: standard, hanafi: hanafi, calendar: context.calendar) {
                days.append(day)
            } else if let times = device.times(
                on: date, at: context.place, in: context.calendar.timeZone, method: context.method
            ),
                      let day = PrayerDay(date: date, device: times, calendar: context.calendar) {
                days.append(day)
            } else {
                unavailable.append(date)
            }
        }
        return PrayerSchedule(days: days, calendar: context.calendar, unavailable: unavailable)
    }

    public func day(for date: CivilDate) -> PrayerDay? {
        days.first { $0.date == date }
    }

    /// The first prayer whose start is strictly after `now` (PRD §5.4). A prayer whose time has begun is
    /// current, not next; after ʿIshaʾ that is tomorrow's Fajr. Nil when the schedule has nothing later.
    public func next(after now: Date, school: SchoolOfLaw) -> ScheduledPrayer? {
        for day in days {
            if let upcoming = day.prayers(for: school).first(where: { $0.time > now }) {
                return upcoming
            }
        }
        return nil
    }
}

extension CivilDate {
    /// `days` consecutive calendar days starting at `start` (the 30-day cache window, the 12-day reminder window).
    public static func window(from start: CivilDate, days: Int) -> [CivilDate] {
        (0..<max(days, 0)).map { start.adding(days: $0) }
    }
}
