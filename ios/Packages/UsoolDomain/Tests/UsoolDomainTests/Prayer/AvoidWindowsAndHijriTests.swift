import Foundation
import Testing
@testable import UsoolDomain

/// "7:29": how a span end reads on the Prayer tab (no AM/PM), in Toronto.
func spanText(_ instant: Date, in calendar: Calendar = Toronto.calendar) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = calendar.timeZone
    formatter.dateFormat = "h:mm"
    return formatter.string(from: instant)
}

func spanText(_ span: AvoidSpan) -> String {
    "\(spanText(span.start)) to \(spanText(span.end))"
}

@Suite("Times to avoid voluntary prayer")
struct AvoidWindowsTests {
    @Test("PR-6 Toronto 2026-11-29: sunrise 7:29 to 7:44, before noon 11:56 to 12:06, sunset 4:28 to 4:43")
    func torontoFromTheAPI() throws {
        let schedule = Toronto.twoDaySchedule()
        let windows = try #require(schedule.avoidWindows(for: Toronto.snapshotDay))
        #expect(windows.source == .api)
        #expect(spanText(windows.sunrise) == "7:29 to 7:44")
        #expect(spanText(windows.beforeNoon) == "11:56 to 12:06")
        #expect(spanText(windows.sunset) == "4:28 to 4:43")
    }

    @Test("PR-6 without the API's windows, the same spans follow from the day's own times")
    func torontoDerived() throws {
        var standard = Toronto.standard
        standard.avoid = nil
        let day = try #require(PrayerDay(standard: standard, hanafi: Toronto.hanafi, calendar: Toronto.calendar))
        #expect(day.avoid.source == .device)
        #expect(spanText(day.avoid.sunrise) == "7:29 to 7:44")
        #expect(spanText(day.avoid.beforeNoon) == "11:56 to 12:06")
        #expect(spanText(day.avoid.sunset) == "4:28 to 4:43")
    }

    @Test("A device day's windows come from its own sunrise, Zuhr and Maghrib")
    func deviceDayWindows() throws {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(), dates: [Toronto.snapshotDay], context: Toronto.context
        )
        let windows = try #require(schedule.avoidWindows(for: Toronto.snapshotDay))
        #expect(windows.source == .device)
        #expect(spanText(windows.sunrise) == "6:30 to 6:45")
        #expect(spanText(windows.beforeNoon) == "11:50 to 12:00")
        #expect(spanText(windows.sunset) == "4:45 to 5:00")
    }

    @Test("Windows the API sends that do not make sense are replaced by the day's own", arguments: [
        APIAvoidTimes(sunrise: .init(start: "7:29", end: "07:44"), beforeNoon: .init(start: "11:56", end: "12:06"),
                      sunset: .init(start: "16:28", end: "16:43")),
        APIAvoidTimes(sunrise: .init(start: "07:29", end: "07:44"), beforeNoon: .init(start: "12:06", end: "11:56"),
                      sunset: .init(start: "16:28", end: "16:43")),
        APIAvoidTimes(sunrise: .init(start: "07:29", end: "07:44"), beforeNoon: .init(start: "11:56", end: "12:06"),
                      sunset: .init(start: "16:43", end: "16:43")),
    ])
    func nonsenseWindowsAreReplaced(avoid: APIAvoidTimes) throws {
        var standard = Toronto.standard
        standard.avoid = avoid
        let day = try #require(PrayerDay(standard: standard, hanafi: Toronto.hanafi, calendar: Toronto.calendar))
        #expect(day.avoid.source == .device)
        #expect(spanText(day.avoid.sunrise) == "7:29 to 7:44")
    }

    @Test("A sunset window after midnight belongs to the night after the date, like Maghrib")
    func sunsetWindowWraps() throws {
        let date = CivilDate(year: 2027, month: 6, day: 21)
        let calendar = Calendar.gregorian("America/Iqaluit")
        var standard = APIPrayerDay(
            date: date, fajr: "01:18", sunrise: "01:35", zuhr: "12:37", asr: "17:31", maghrib: "00:05", isha: "00:30"
        )
        standard.avoid = APIAvoidTimes(
            sunrise: .init(start: "01:35", end: "01:50"), beforeNoon: .init(start: "12:27", end: "12:37"),
            sunset: .init(start: "23:50", end: "00:05")
        )
        var hanafi = standard
        hanafi.asr = "18:56"
        let day = try #require(PrayerDay(standard: standard, hanafi: hanafi, calendar: calendar))
        #expect(day.avoid.source == .api)
        #expect(day.avoid.sunset.start == calendar.instant(date, 23, 50))
        #expect(day.avoid.sunset.end == calendar.instant(date.adding(days: 1), 0, 5))
    }

    @Test("No windows for a date the schedule does not have")
    func noDayNoWindows() {
        #expect(Toronto.twoDaySchedule().avoidWindows(for: CivilDate(year: 2026, month: 12, day: 5)) == nil)
    }
}

@Suite("Hijri date")
struct HijriDateTests {
    @Test("Toronto 2026-11-29 shows the API's Hijri date, 19 Jumada al-Thani 1448 (month 6)")
    func apiHijriShown() throws {
        let day = try #require(Toronto.twoDaySchedule().day(for: Toronto.snapshotDay))
        #expect(day.hijri == HijriDate(day: 19, month: 6, year: 1448, monthName: "(API month name)", source: .api))
    }

    struct HijriCase: Sendable, CustomTestStringConvertible {
        let why: String
        let civil: String
        let api: APIHijriDate?
        let shown: HijriDate
        var testDescription: String { why }
    }

    static let hijriCases: [HijriCase] = [
        HijriCase(why: "API agrees with Umm al-Qura", civil: "2026-11-29",
                  api: APIHijriDate(day: 19, month: 6, monthName: "m", year: 1448),
                  shown: HijriDate(day: 19, month: 6, year: 1448, monthName: "m", source: .api)),
        HijriCase(why: "API differs (a local sighting a day later): the API wins", civil: "2026-11-29",
                  api: APIHijriDate(day: 18, month: 6, monthName: "m", year: 1448),
                  shown: HijriDate(day: 18, month: 6, year: 1448, monthName: "m", source: .api)),
        HijriCase(why: "no API value: Umm al-Qura on the phone", civil: "2026-11-29", api: nil,
                  shown: HijriDate(day: 19, month: 6, year: 1448, monthName: nil, source: .device)),
        HijriCase(why: "API value out of range: Umm al-Qura on the phone", civil: "2026-11-29",
                  api: APIHijriDate(day: 31, month: 6, monthName: "m", year: 1448),
                  shown: HijriDate(day: 19, month: 6, year: 1448, monthName: nil, source: .device)),
        HijriCase(why: "API month 13: Umm al-Qura on the phone", civil: "2026-11-29",
                  api: APIHijriDate(day: 1, month: 13, monthName: "m", year: 1448),
                  shown: HijriDate(day: 19, month: 6, year: 1448, monthName: nil, source: .device)),
        HijriCase(why: "offline, start of Ramadan 1448 by Umm al-Qura", civil: "2027-02-08", api: nil,
                  shown: HijriDate(day: 1, month: 9, year: 1448, monthName: nil, source: .device)),
        HijriCase(why: "offline, across the Hijri new year", civil: "2027-06-21", api: nil,
                  shown: HijriDate(day: 16, month: 1, year: 1449, monthName: nil, source: .device)),
        HijriCase(why: "offline, across the Gregorian new year", civil: "2027-01-01", api: nil,
                  shown: HijriDate(day: 23, month: 7, year: 1448, monthName: nil, source: .device)),
    ]

    @Test("The Hijri date is the API's for the civil date when present, else the phone's", arguments: hijriCases)
    func apiVersusOffline(_ testCase: HijriCase) throws {
        let civil = try #require(CivilDate(iso: testCase.civil))
        #expect(HijriDate.shown(api: testCase.api, for: civil) == testCase.shown)
    }

    @Test("The offline Hijri date depends on the civil date only, not the zone or time it is read in")
    func offlineIgnoresZone() {
        let date = Toronto.snapshotDay
        #expect(HijriDate.offline(for: date) == HijriDate.offline(for: CivilDate(year: 2026, month: 11, day: 29)))
        #expect(HijriDate.offline(for: date).day == 19)
        #expect(HijriDate.offline(for: date.adding(days: 1)).day == 20)
    }

    @Test("A device day carries the phone's Hijri date")
    func deviceDayHijri() throws {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(), dates: [Toronto.snapshotDay], context: Toronto.context
        )
        let day = try #require(schedule.day(for: Toronto.snapshotDay))
        #expect(day.hijri == HijriDate(day: 19, month: 6, year: 1448, monthName: nil, source: .device))
    }
}
