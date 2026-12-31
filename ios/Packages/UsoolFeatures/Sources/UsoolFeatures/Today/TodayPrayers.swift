import Foundation
import UsoolDomain
import UsoolUI

/// What the Next prayer card shows from the schedule (PRD §6.3): the next prayer, and today's five ticks. Today is
/// the local civil day of `now`, so the ticks reset at midnight, not at Maghrib. A prayer whose time has begun can be
/// ticked; a later one has not started.
struct TodayPrayers: Equatable {
    struct Tick: Equatable, Identifiable {
        let name: PrayerName
        let time: Date
        let state: PrayerTickState

        var id: String { name.rawValue }
    }

    let day: PrayerDay?
    let next: ScheduledPrayer?
    let ticks: [Tick]

    static func build(
        schedule: PrayerSchedule, school: SchoolOfLaw, prayed: Set<PrayerName>, now: Date
    ) -> TodayPrayers {
        let today = CivilDate.containing(now, in: schedule.calendar)
        let day = schedule.day(for: today)
        let ticks = (day?.prayers(for: school) ?? []).map { prayer in
            let state: PrayerTickState = if prayed.contains(prayer.name) {
                .done
            } else if prayer.time <= now {
                .todo
            } else {
                .notStarted
            }
            return Tick(name: prayer.name, time: prayer.time, state: state)
        }
        return TodayPrayers(day: day, next: schedule.next(after: now, school: school), ticks: ticks)
    }
}
