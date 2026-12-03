import Foundation
@testable import UsoolDomain

extension Calendar {
    /// A Gregorian calendar pinned to one zone, so no test reads the machine's settings.
    static func gregorian(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    /// The instant of a local wall-clock time in this calendar's zone.
    func instant(_ date: CivilDate, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
        let parts = DateComponents(
            year: date.year, month: date.month, day: date.day, hour: hour, minute: minute, second: second
        )
        return self.date(from: parts)!
    }
}

/// "6:04 AM": how a time reads on the prototype, in the given zone.
func clockText(_ instant: Date, in calendar: Calendar = Toronto.calendar) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = calendar.timeZone
    formatter.dateFormat = "h:mm a"
    return formatter.string(from: instant)
}

/// Toronto, 2026-11-29: the prototype's snapshot (content/fixtures/toronto-2026-11-29.yaml), recorded from
/// islamicapi.com with ISNA (method 2), school 1 and school 2, written as the API's 24-hour local clocks.
enum Toronto {
    static let calendar = Calendar.gregorian("America/Toronto")
    static let snapshotDay = CivilDate(year: 2026, month: 11, day: 29)
    static let nextDay = CivilDate(year: 2026, month: 11, day: 30)

    /// The fixture's avoid spans (7:29–7:44, 11:56–12:06, 4:28–4:43) and Hijri date (19th of month 6, 1448).
    /// The month name stands in for whatever text the API sends; the domain only passes it through.
    static let standard = APIPrayerDay(
        date: snapshotDay, fajr: "06:04", sunrise: "07:29", zuhr: "12:06", asr: "14:24", maghrib: "16:43",
        isha: "18:08",
        hijri: APIHijriDate(day: 19, month: 6, monthName: "(API month name)", year: 1448),
        avoid: APIAvoidTimes(
            sunrise: .init(start: "07:29", end: "07:44"),
            beforeNoon: .init(start: "11:56", end: "12:06"),
            sunset: .init(start: "16:28", end: "16:43")
        )
    )
    static let hanafi = APIPrayerDay(
        date: snapshotDay, fajr: "06:04", sunrise: "07:29", zuhr: "12:06", asr: "15:01", maghrib: "16:43", isha: "18:08"
    )

    /// 30 Nov is not in the snapshot. These are Adhan Swift's ISNA minutes for that day, used as a plausible tomorrow.
    static let standardNext = APIPrayerDay(
        date: nextDay, fajr: "06:05", sunrise: "07:30", zuhr: "12:07", asr: "14:23", maghrib: "16:42", isha: "18:07"
    )
    static let hanafiNext = APIPrayerDay(
        date: nextDay, fajr: "06:05", sunrise: "07:30", zuhr: "12:07", asr: "15:00", maghrib: "16:42", isha: "18:07"
    )

    /// 29 and 30 Nov, both from the API.
    static func twoDaySchedule() -> PrayerSchedule {
        let days = [
            PrayerDay(standard: standard, hanafi: hanafi, calendar: calendar),
            PrayerDay(standard: standardNext, hanafi: hanafiNext, calendar: calendar),
        ].compactMap { $0 }
        return PrayerSchedule(days: days, calendar: calendar)
    }

    static func at(_ hour: Int, _ minute: Int, _ second: Int = 0, on date: CivilDate = snapshotDay) -> Date {
        calendar.instant(date, hour, minute, second)
    }

    static let place = PrayerPlace(latitude: 43.6532, longitude: -79.3832)
    static let context = PrayerContext(place: place, method: .isna, calendar: calendar)
    static let api = APIPrayerTimes(standard: [standard, standardNext], hanafi: [hanafi, hanafiNext])
}

/// A device calculator with obviously-not-API times (05:00, 06:30, 12:00, 15:00, 15:40, 17:00, 18:30 local),
/// so a test can tell which days it filled.
struct StubCalculator: DeviceCalculator {
    var calendar: Calendar = Toronto.calendar
    /// Dates where the sun neither rises nor sets.
    var noSun: Set<CivilDate> = []
    /// Dates where the calculator returns times in the wrong order.
    var scrambled: Set<CivilDate> = []

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        guard !noSun.contains(date) else { return nil }
        func local(_ hour: Int, _ minute: Int) -> Date { calendar.instant(date, hour, minute) }
        let fajr = scrambled.contains(date) ? local(7, 0) : local(5, 0)
        return DeviceDayTimes(
            fajr: fajr, sunrise: local(6, 30), zuhr: local(12, 0), asr: local(15, 0), asrHanafi: local(15, 40),
            maghrib: local(17, 0), isha: local(18, 30)
        )
    }
}
