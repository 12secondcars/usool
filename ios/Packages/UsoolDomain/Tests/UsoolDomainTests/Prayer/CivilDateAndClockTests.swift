import Foundation
import Testing
@testable import UsoolDomain

@Suite("Civil dates and API clocks")
struct CivilDateAndClockTests {
    @Test("ISO dates parse and print as YYYY-MM-DD", arguments: ["2026-11-29", "2028-02-29", "0999-01-01"])
    func isoRoundTrip(text: String) throws {
        let date = try #require(CivilDate(iso: text))
        #expect(date.description == text)
    }

    @Test("Malformed or impossible ISO dates are rejected", arguments: [
        "", "2026-11-31", "2027-02-29", "2026-13-01", "2026-00-10", "2026-1-05", "29-11-2026", "2026/11/29",
    ])
    func isoRejects(text: String) {
        #expect(CivilDate(iso: text) == nil)
    }

    @Test("Out-of-range parts roll over the way the Gregorian calendar does")
    func normalises() {
        #expect(CivilDate(year: 2026, month: 11, day: 31) == CivilDate(year: 2026, month: 12, day: 1))
        #expect(CivilDate(year: 2027, month: 13, day: 1) == CivilDate(year: 2028, month: 1, day: 1))
        #expect(CivilDate(year: 2027, month: 0, day: 15).description == "2026-12-15")
        #expect(CivilDate(year: 2027, month: -1, day: 15).description == "2026-11-15")
        #expect(CivilDate(year: 2028, month: 3, day: 0).description == "2028-02-29")
        #expect(CivilDate(year: 2027, month: 1, day: -30).description == "2026-12-01")
    }

    @Test("Every day from 1900 to 2100 matches Foundation's Gregorian calendar, one day at a time")
    func matchesFoundationForTwoCenturies() throws {
        let utc = Calendar.gregorian("UTC")
        var instant = try #require(utc.date(from: DateComponents(year: 1900, month: 1, day: 1, hour: 12)))
        var civil = CivilDate(year: 1900, month: 1, day: 1)
        var mismatches: [String] = []
        while civil.year <= 2100 {
            let parts = utc.dateComponents([.year, .month, .day], from: instant)
            if (parts.year, parts.month, parts.day) != (civil.year, civil.month, civil.day)
                || CivilDate.containing(instant, in: utc) != civil {
                mismatches.append("\(civil) vs \(parts)")
            }
            civil = civil.adding(days: 1)
            instant = try #require(utc.date(byAdding: .day, value: 1, to: instant))
        }
        #expect(mismatches.isEmpty, "\(mismatches.prefix(5))")
    }

    struct AddCase: Sendable {
        let from: String
        let days: Int
        let lands: String
    }

    @Test("Adding days crosses months, years, leap days and both 2027 DST changes", arguments: [
        AddCase(from: "2026-11-29", days: 1, lands: "2026-11-30"),
        AddCase(from: "2026-11-30", days: 1, lands: "2026-12-01"),
        AddCase(from: "2027-12-31", days: 1, lands: "2028-01-01"),
        AddCase(from: "2028-02-28", days: 1, lands: "2028-02-29"),
        AddCase(from: "2027-03-13", days: 1, lands: "2027-03-14"),
        AddCase(from: "2027-11-06", days: 1, lands: "2027-11-07"),
        AddCase(from: "2026-11-29", days: 11, lands: "2026-12-10"),
        AddCase(from: "2026-12-10", days: -11, lands: "2026-11-29"),
    ])
    func addingDays(_ testCase: AddCase) throws {
        let start = try #require(CivilDate(iso: testCase.from))
        #expect(start.adding(days: testCase.days).description == testCase.lands)
    }

    @Test("Dates order by year, then month, then day")
    func ordering() {
        let dates = ["2027-01-01", "2026-12-31", "2026-11-30", "2026-11-29"].compactMap(CivilDate.init(iso:))
        #expect(dates.sorted().map(\.description) == ["2026-11-29", "2026-11-30", "2026-12-31", "2027-01-01"])
    }

    @Test("The civil date of an instant depends on the zone it is read in")
    func civilDateDependsOnZone() {
        let instant = Toronto.at(22, 0)
        #expect(CivilDate.containing(instant, in: Toronto.calendar).description == "2026-11-29")
        #expect(CivilDate.containing(instant, in: .gregorian("Europe/London")).description == "2026-11-30")
    }

    @Test("A non-Gregorian calendar is read as Gregorian in the same zone")
    func nonGregorianCalendarIsNormalised() {
        var islamic = Calendar(identifier: .islamicUmmAlQura)
        islamic.timeZone = Toronto.calendar.timeZone
        let instant = Toronto.at(9, 0)
        #expect(CivilDate.containing(instant, in: islamic) == Toronto.snapshotDay)
        #expect(Toronto.snapshotDay.instant(at: ClockTime(hour: 9, minute: 0)!, in: islamic) == instant)
    }

    @Test("Clocks are HH:MM, 24 hour", arguments: ["00:00", "06:04", "12:06", "23:59"])
    func clocksParse(text: String) throws {
        let clock = try #require(ClockTime(text))
        #expect(String(format: "%02d:%02d", clock.hour, clock.minute) == text)
    }

    @Test("Anything else is not a clock",
          arguments: ["", "6:04", "06:4", "24:00", "12:60", "-1:00", "ab:cd", "06-04", "06:04:00", "06:04 "])
    func clocksReject(text: String) {
        #expect(ClockTime(text) == nil)
    }

    @Test("Clock parts must be in range")
    func clockPartsInRange() {
        #expect(ClockTime(hour: 23, minute: 59) != nil)
        #expect(ClockTime(hour: 24, minute: 0) == nil)
        #expect(ClockTime(hour: 0, minute: -1) == nil)
    }
}

@Suite("Reading an API day")
struct APIPrayerDayTests {
    @Test("An ʿIshaʾ or Maghrib clock earlier than Zuhr belongs to the night after the date")
    func lateTimesWrapPastMidnight() throws {
        let date = CivilDate(year: 2027, month: 6, day: 21)
        let calendar = Calendar.gregorian("America/Iqaluit")
        let standard = APIPrayerDay(
            date: date, fajr: "01:18", sunrise: "01:35", zuhr: "12:37", asr: "17:31", maghrib: "23:52", isha: "00:20"
        )
        var hanafi = standard
        hanafi.asr = "18:56"
        let day = try #require(PrayerDay(standard: standard, hanafi: hanafi, calendar: calendar))
        #expect(day.maghrib == calendar.instant(date, 23, 52))
        #expect(day.isha == calendar.instant(date.adding(days: 1), 0, 20))

        var bothLate = standard
        bothLate.maghrib = "00:05"
        bothLate.isha = "00:30"
        hanafi.maghrib = "00:05"
        let wrapped = try #require(PrayerDay(standard: bothLate, hanafi: hanafi, calendar: calendar))
        #expect(wrapped.maghrib == calendar.instant(date.adding(days: 1), 0, 5))
        #expect(wrapped.isha == calendar.instant(date.adding(days: 1), 0, 30))
    }

    struct BadPayload: Sendable, CustomTestStringConvertible {
        let why: String
        let standard: APIPrayerDay
        let hanafi: APIPrayerDay
        var testDescription: String { why }
    }

    static let badPayloads: [BadPayload] = {
        let good = Toronto.standard
        func edited(_ change: (inout APIPrayerDay) -> Void) -> APIPrayerDay {
            var copy = good
            change(&copy)
            return copy
        }
        return [
            BadPayload(why: "unreadable clock", standard: edited { $0.fajr = "6:04" }, hanafi: Toronto.hanafi),
            BadPayload(why: "unreadable Hanafi ʿAsr", standard: good, hanafi: edited { $0.asr = "3:01 PM" }),
            BadPayload(why: "Fajr after sunrise", standard: edited { $0.fajr = "07:30" }, hanafi: Toronto.hanafi),
            BadPayload(why: "ʿAsr before Zuhr", standard: edited { $0.asr = "11:00" }, hanafi: Toronto.hanafi),
            BadPayload(why: "Hanafi ʿAsr before standard", standard: good, hanafi: edited { $0.asr = "14:00" }),
            BadPayload(why: "Hanafi ʿAsr after Maghrib", standard: good, hanafi: edited { $0.asr = "16:50" }),
            BadPayload(why: "the two schools for different dates", standard: good, hanafi: Toronto.hanafiNext),
        ]
    }()

    @Test("A payload that does not make sense is refused, never guessed at", arguments: badPayloads)
    func refusesNonsense(_ payload: BadPayload) {
        #expect(PrayerDay(standard: payload.standard, hanafi: payload.hanafi, calendar: Toronto.calendar) == nil)
    }
}
