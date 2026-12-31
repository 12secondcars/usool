import Foundation
import UsoolDomain

/// What the Prayer tab shows for today (PRD 6.10): the five prayers for the reader's school, the next one outlined,
/// and what the fast, the times to avoid and the footnote need. Today is the local civil day of `now`; after ʿIshaʾ
/// the next prayer is tomorrow's Fajr, so none of today's cards is outlined.
struct PrayerTabDay: Equatable {
    struct Prayer: Equatable, Identifiable {
        let name: PrayerName
        let time: Date
        let description: PrayerDescription
        let isNext: Bool

        var id: String { name.rawValue }

        /// The frame's script (prototype/Times.dc.html): 2, 4, 4, 3 and 4 prayer-units.
        var units: Int {
            switch name {
            case .fajr: 2
            case .maghrib: 3
            case .zuhr, .asr, .isha: 4
            }
        }

        /// Fajr, Maghrib and ʿIshaʾ have the Quran aloud in the first two units (the frame's script).
        var firstTwoAloud: Bool { name == .fajr || name == .maghrib || name == .isha }
    }

    let day: PrayerDay
    let prayers: [Prayer]
    /// The reader follows Hanafi ʿAsr, so the footnote names the standard time as the other one.
    let followsHanafiAsr: Bool

    var suhurEnds: Date { day.fajr }
    var iftar: Date { day.maghrib }
    var fastLength: TimeInterval { day.maghrib.timeIntervalSince(day.fajr) }
    var avoid: AvoidWindows { day.avoid }

    static func build(schedule: PrayerSchedule, school: SchoolOfLaw, now: Date) -> PrayerTabDay? {
        guard let day = schedule.day(for: CivilDate.containing(now, in: schedule.calendar)) else { return nil }
        let next = schedule.next(after: now, school: school)
        let prayers = day.prayers(for: school).map { prayer in
            Prayer(
                name: prayer.name, time: prayer.time, description: prayer.description,
                isNext: next?.name == prayer.name && next?.date == prayer.date
            )
        }
        return PrayerTabDay(day: day, prayers: prayers, followsHanafiAsr: school.asrMethod == .hanafi)
    }
}
