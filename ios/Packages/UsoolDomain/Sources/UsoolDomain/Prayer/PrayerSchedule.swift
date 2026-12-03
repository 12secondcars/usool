import Foundation

/// Consecutive days of prayer times for one place, in that place's time zone.
public struct PrayerSchedule: Hashable, Sendable {
    /// In date order, one per date.
    public let days: [PrayerDay]
    /// Gregorian, in the place's time zone: it decides which civil day an instant belongs to.
    public let calendar: Calendar

    public init(days: [PrayerDay], calendar: Calendar) {
        var seen = Set<CivilDate>()
        self.days = days.sorted { $0.date < $1.date }.filter { seen.insert($0.date).inserted }
        self.calendar = calendar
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
