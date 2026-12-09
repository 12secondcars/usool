import Foundation
@testable import UsoolPlatform

/// Fixed clocks, zones and plans for the scheduler tests. Plans come from Adhan Swift (ISNA), five prayers a day,
/// shaped the way `UsoolFeatures` will shape `UsoolDomain.PlannedNotification` (id "prayer.<date>.<name>.<epoch>").
enum Reminders {
    static func calendar(_ zone: String, _ identifier: Calendar.Identifier = .gregorian) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    static let toronto = calendar("America/Toronto")
    static let vancouver = calendar("America/Vancouver")

    /// Toronto, 29 Nov 2026, 13:00: after Zuhr, before ʿAsr (the prototype's day).
    static let now = toronto.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 13))!

    struct Place {
        let latitude: Double
        let longitude: Double
        let zone: Calendar
    }

    static let torontoPlace = Place(latitude: 43.6532, longitude: -79.3832, zone: toronto)
    static let vancouverPlace = Place(latitude: 49.2827, longitude: -123.1207, zone: vancouver)

    /// Every prayer from `from` for `days` days, after `after`, earliest first.
    static func plan(at place: Place, from: DateComponents = DateComponents(year: 2026, month: 11, day: 29),
                     days: Int = 13, after: Date = now) -> [ReminderRequest] {
        let calculator = AdhanPrayerCalculator()
        let first = place.zone.date(from: from)!
        var reminders: [ReminderRequest] = []
        for offset in 0..<days {
            let date = place.zone.date(byAdding: .day, value: offset, to: first)!
            let civil = place.zone.dateComponents([.year, .month, .day], from: date)
            let day = calculator.day(
                on: civil, latitude: place.latitude, longitude: place.longitude, timeZone: place.zone.timeZone,
                method: .isna
            )!
            let prayers = [
                ("fajr", day.fajr), ("zuhr", day.zuhr), ("asr", day.asr), ("maghrib", day.maghrib), ("isha", day.isha),
            ]
            let stamp = String(format: "%04d-%02d-%02d", civil.year!, civil.month!, civil.day!)
            for (name, time) in prayers where time > after {
                reminders.append(ReminderRequest(
                    identifier: "prayer.\(stamp).\(name).\(Int(time.timeIntervalSince1970))",
                    title: name, body: clock(time, in: place.zone), fireAt: time, playsSound: true
                ))
            }
        }
        return reminders.sorted { $0.fireAt < $1.fireAt }
    }

    /// The next 60 with every prayer on, as `NotificationPlan.make`'s 12-day window gives them (15 days of times
    /// leaves 60 even a day later).
    static func sixty(at place: Place, after: Date = now) -> [ReminderRequest] {
        Array(plan(at: place, days: 15, after: after).prefix(60))
    }

    static func clock(_ instant: Date, in calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: instant)
    }

    static func adds(_ calls: [RecordingNotificationCenter.Call]) -> [String] {
        calls.compactMap { if case let .add(identifier) = $0 { identifier } else { nil } }
    }

    static func removes(_ calls: [RecordingNotificationCenter.Call]) -> [[String]] {
        calls.compactMap { if case let .remove(identifiers) = $0 { identifiers } else { nil } }
    }
}
