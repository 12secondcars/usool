import Foundation
import Testing
@testable import UsoolDomain

/// The H-36 rule (`HourApartTests`) on the day before a run of dates, and on Josh's real recordings of the Toronto
/// clock-change days against Adhan Swift's minutes for them (`DaylightSavingAndZoneTests.transitions`).
@Suite("The API's clocks an hour off the phone's: the day before, and the recordings (H-36)")
struct HourApartEveAndRecordingTests {
    // MARK: The day before a run of dates

    static let anchorage = AfterMidnightTests.anchorage
    let june21 = CivilDate(year: 2027, month: 6, day: 21)
    let june22 = CivilDate(year: 2027, month: 6, day: 22)

    @Test("The day before follows the same rule: kept for the device's ʿIshaʾ after midnight (Anchorage, June)")
    func dayBeforeKeptForTheDevicesIsha() throws {
        let calendar = AnchorageJuneStub.calendar
        // AnchorageJuneStub's 21 and 22 June, written an hour behind: ʿIshaʾ reads 23:22, before midnight.
        var api = apiTimes([
            "2027-06-21 02:41 03:20 13:02 17:46 19:07 22:43 23:22",
            "2027-06-22 02:41 03:20 13:02 17:46 19:07 22:43 23:22",
        ])
        let eveHijri = APIHijriDate(day: 15, month: 1, monthName: "(API month name)", year: 1449)
        api.standard[0].hijri = eveHijri
        let schedule = PrayerSchedule.build(
            api: api, device: AnchorageJuneStub(), dates: [june22], context: Self.anchorage
        )
        #expect(schedule.days.map(\.date) == [june21, june22])
        #expect(schedule.days.map(\.source) == [.device, .device])
        let eve = try #require(schedule.day(for: june21))
        #expect(eve.isha == calendar.instant(june22, 0, 22))
        #expect(eve.hijri == HijriDate.shown(api: eveHijri, for: june21))

        let next = try #require(schedule.next(after: calendar.instant(june22, 0, 10), school: .maliki))
        #expect(next.name == .isha)
        #expect(next.date == june21)
        #expect(next.source == .device)
        #expect(next.time == calendar.instant(june22, 0, 22))
    }

    @Test("The day before follows the same rule: dropped when the device's ʿIshaʾ is before midnight")
    func dayBeforeDroppedForTheDevicesIsha() throws {
        let api = apiTimes([
            "2027-06-21 03:42 04:21 14:02 18:46 20:07 23:42 00:21",
            "2027-06-22 03:42 04:21 14:02 18:46 20:07 23:43 00:21",
        ])
        let device = OffsetStub(base: api, calendar: AnchorageJuneStub.calendar, shift: -60)
        let schedule = PrayerSchedule.build(api: api, device: device, dates: [june22], context: Self.anchorage)
        #expect(schedule.days.map(\.date) == [june22])
        #expect(try #require(schedule.day(for: june22)).isha == AnchorageJuneStub.calendar.instant(june22, 23, 21))
    }

    // MARK: The real recordings

    struct RecordedCase: Sendable, CustomTestStringConvertible {
        let date: String
        /// +1 when the API's clocks are an hour behind the wall clock after the change, -1 when ahead.
        let sign: Int
        var testDescription: String { "Toronto \(date)" }
        var transition: DaylightSavingAndZoneTests.Transition? {
            DaylightSavingAndZoneTests.transitions.first { $0.rows.contains { $0.hasPrefix(date) } }
        }
    }

    static let recordedChanges = [
        RecordedCase(date: "2027-03-14", sign: 1),
        RecordedCase(date: "2027-11-07", sign: -1),
    ]

    @Test("Recorded clock-change days (school 1 and 2) against Adhan's minutes: the device's day, the API's Hijri date",
          arguments: recordedChanges)
    func recordedClockChangeDay(_ testCase: RecordedCase) throws {
        let civil = try #require(CivilDate(iso: testCase.date))
        let api = try Recording.toronto(testCase.date)
        let fromAPI = try #require(
            PrayerDay(standard: api.standard[0], hanafi: api.hanafi[0], calendar: Toronto.calendar)
        )
        let row = try #require(testCase.transition?.rows.first { $0.hasPrefix(testCase.date) })
        let device = OffsetStub(base: apiTimes([row]), shift: 0)
        let schedule = PrayerSchedule.build(api: api, device: device, dates: [civil], context: Toronto.context)
        let day = try #require(schedule.day(for: civil))

        // H-36: on these days sunrise, Zuhr and Maghrib are 59 to 61 minutes apart, all the same way.
        let gaps = [DayTime.sunrise, .zuhr, .maghrib].map {
            Int($0.of(day).timeIntervalSince($0.of(fromAPI)) / 60)
        }
        #expect(gaps.allSatisfy { (59...61).contains($0 * testCase.sign) }, "\(gaps)")

        #expect(day.source == .device)
        #expect(zip(DayTime.all(of: day), row.split(separator: " ").dropFirst()).allSatisfy { instant, clock in
            ClockTime.of(instant, in: Toronto.calendar) == ClockTime(String(clock))
        })
        #expect(day.hijri == fromAPI.hijri)
        #expect(day.hijri.source == .api)
        #expect(day.avoid.source == .device)
        #expect(fromAPI.avoid.source == .api)
    }

    @Test("Across a recorded change only the change day moves to the device; no prayer is doubled or missed",
          arguments: recordedChanges)
    func windowAcrossARecordedChange(_ testCase: RecordedCase) throws {
        let transition = try #require(testCase.transition)
        // Adhan's minutes stand in for the API on the other days (as in DaylightSavingAndZoneTests).
        var api = apiTimes(transition.rows.filter { !$0.hasPrefix(testCase.date) })
        let recorded = try Recording.toronto(testCase.date)
        api.standard += recorded.standard
        api.hanafi += recorded.hanafi
        let schedule = PrayerSchedule.build(
            api: api, device: OffsetStub(base: apiTimes(transition.rows), shift: 0),
            dates: CivilDate.window(from: transition.first, days: 5), context: Toronto.context
        )
        #expect(schedule.days.map(\.source) == [.api, .api, .device, .api, .api])

        var seen: [ScheduledPrayer] = []
        var now = Toronto.calendar.instant(transition.first, 0, 0)
        while let next = schedule.next(after: now, school: .hanafi), seen.count < 30 {
            seen.append(next)
            now = next.time
        }
        #expect(seen.map(\.name) == Array(repeating: PrayerName.allCases, count: 5).flatMap { $0 })
        #expect(seen.allSatisfy { CivilDate.containing($0.time, in: Toronto.calendar) == $0.date })
    }
}
