import Foundation
import Testing
@testable import UsoolDomain

/// Fixed local clocks (4:45, 6:00, 12:16, 15:40, 16:20, 18:33, 19:45) in whatever zone it is given, like a
/// calculator that honours the zone.
struct LocalClockStub: DeviceCalculator {
    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        var calendar = Calendar.gregorian("UTC")
        calendar.timeZone = timeZone
        func local(_ hour: Int, _ minute: Int) -> Date { calendar.instant(date, hour, minute) }
        return DeviceDayTimes(
            fajr: local(4, 45), sunrise: local(6, 0), zuhr: local(12, 16), asr: local(15, 40),
            asrHanafi: local(16, 20), maghrib: local(18, 33), isha: local(19, 45)
        )
    }
}

/// Reads the date as a UTC day and puts noon on it by longitude, whatever zone it is given: the shape of the
/// PR-9 doubt finding. At 171.8°W, "29 Nov" comes back as 29 Nov 23:16 UTC, which is 30 Nov 12:16 in Apia.
struct UTCDayStub: DeviceCalculator {
    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        let utc = Calendar.gregorian("UTC")
        func at(_ hour: Int, _ minute: Int) -> Date { utc.instant(date, hour, minute) }
        return DeviceDayTimes(
            fajr: at(15, 45), sunrise: at(17, 0), zuhr: at(23, 16), asr: at(26, 40), asrHanafi: at(27, 20),
            maghrib: at(29, 33), isha: at(30, 45)
        )
    }
}

@Suite("Device days on the place's own clock")
struct DeviceZoneTests {
    static let apia = PrayerContext(
        place: PrayerPlace(latitude: -13.8333, longitude: -171.7667), method: .isna,
        calendar: .gregorian("Pacific/Apia")
    )
    static let pagoPago = PrayerContext(
        place: PrayerPlace(latitude: -14.2756, longitude: -170.7020), method: .isna,
        calendar: .gregorian("Pacific/Pago_Pago")
    )
    let date = CivilDate(year: 2026, month: 11, day: 29)

    @Test("PR-9 the device is asked for the date on the place's clock (Apia, UTC+13)")
    func deviceGetsThePlacesZone() throws {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: LocalClockStub(), dates: [date], context: Self.apia
        )
        let day = try #require(schedule.day(for: date))
        #expect(day.zuhr == Self.apia.calendar.instant(date, 12, 16))
        #expect(day.source == .device)
        #expect(schedule.unavailable.isEmpty)
    }

    @Test("PR-9 a device day that is not on the requested date is refused, never relabelled (Apia, UTC+13)")
    func wrongDayIsRefused() {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: UTCDayStub(), dates: [date], context: Self.apia
        )
        #expect(schedule.days.isEmpty)
        #expect(schedule.unavailable == [date])
    }

    @Test("The same UTC-day answer is the right day in Pago Pago (UTC-11), so only the wrong day is refused")
    func rightDayIsKept() throws {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: UTCDayStub(), dates: [date], context: Self.pagoPago
        )
        let day = try #require(schedule.day(for: date))
        #expect(clockText(day.zuhr, in: Self.pagoPago.calendar) == "12:16 PM")
    }

    struct PartHourCase: Sendable, CustomTestStringConvertible {
        let zone: String
        let date: String
        /// Zuhr "12:00" on the place's clock, as a UTC wall clock: "YYYY-MM-DD HH:MM".
        let utcNoon: String
        var testDescription: String { "\(zone) \(date)" }
    }

    @Test("API clocks in zones 30 or 45 minutes off the hour become the right instants, either side of DST",
          arguments: [
              PartHourCase(zone: "Asia/Kathmandu", date: "2026-11-29", utcNoon: "2026-11-29 06:15"),
              PartHourCase(zone: "Asia/Kolkata", date: "2026-11-29", utcNoon: "2026-11-29 06:30"),
              PartHourCase(zone: "America/St_Johns", date: "2026-11-29", utcNoon: "2026-11-29 15:30"),
              PartHourCase(zone: "America/St_Johns", date: "2027-06-21", utcNoon: "2027-06-21 14:30"),
              PartHourCase(zone: "Pacific/Chatham", date: "2026-11-29", utcNoon: "2026-11-28 22:15"),
              PartHourCase(zone: "Pacific/Chatham", date: "2027-06-21", utcNoon: "2027-06-20 23:15"),
          ])
    func partHourZones(_ testCase: PartHourCase) throws {
        let calendar = Calendar.gregorian(testCase.zone)
        let times = apiTimes(["\(testCase.date) 05:15 06:30 12:00 15:00 15:45 17:15 18:30"])
        let day = try #require(PrayerDay(
            standard: times.standard[0], hanafi: times.hanafi[0], calendar: calendar
        ))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        #expect(formatter.string(from: day.zuhr) == testCase.utcNoon)
        #expect(day.isha.timeIntervalSince(day.fajr) == (13 * 60 + 15) * 60)
    }
}
