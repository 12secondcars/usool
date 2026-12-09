import Foundation
import Testing
@testable import UsoolDomain

@Suite("Prayer schedule: which prayer is next")
struct PrayerScheduleTests {
    let schedule = Toronto.twoDaySchedule()

    @Test("Toronto 2026-11-29 reads 6:04, 7:29, 12:06, 2:24, 3:01, 4:43, 6:08 (the prototype snapshot)")
    func torontoSnapshotReadsLikeThePrototype() throws {
        let day = try #require(schedule.day(for: Toronto.snapshotDay))
        #expect(clockText(day.fajr) == "6:04 AM")
        #expect(clockText(day.sunrise) == "7:29 AM")
        #expect(clockText(day.zuhr) == "12:06 PM")
        #expect(clockText(day.asr) == "2:24 PM")
        #expect(clockText(day.asrHanafi) == "3:01 PM")
        #expect(clockText(day.maghrib) == "4:43 PM")
        #expect(clockText(day.isha) == "6:08 PM")
        #expect(day.source == .api)
    }

    @Test("PR-1 Toronto 2026-11-29 13:00, Maliki: next is ʿAsr at 2:24 PM")
    func nextAfterOnePMIsAsr() throws {
        let next = try #require(schedule.next(after: Toronto.at(13, 0), school: .maliki))
        #expect(next.name == .asr)
        #expect(next.date == Toronto.snapshotDay)
        #expect(clockText(next.time) == "2:24 PM")
    }

    @Test("PR-3 after ʿIshaʾ (18:30) the next prayer is tomorrow's Fajr", arguments: SchoolOfLaw.allCases)
    func afterIshaNextIsTomorrowsFajr(school: SchoolOfLaw) throws {
        let next = try #require(schedule.next(after: Toronto.at(18, 30), school: school))
        #expect(next.name == .fajr)
        #expect(next.date == Toronto.nextDay)
        #expect(next.time == Toronto.at(6, 5, on: Toronto.nextDay))
    }

    @Test("PR-4 23:59:59 to 00:00:00: next stays tomorrow's Fajr while the tick day moves on")
    func midnightKeepsNextPrayer() throws {
        let lastSecond = Toronto.at(23, 59, 59)
        let midnight = Toronto.at(0, 0, 0, on: Toronto.nextDay)
        let before = try #require(schedule.next(after: lastSecond, school: .maliki))
        let after = try #require(schedule.next(after: midnight, school: .maliki))
        #expect(before == after)
        #expect(after.name == .fajr)
        #expect(after.date == Toronto.nextDay)
        // Prayer ticks and the dhikr counter are keyed by the local civil date, which changes here.
        #expect(CivilDate.containing(lastSecond, in: Toronto.calendar) == Toronto.snapshotDay)
        #expect(CivilDate.containing(midnight, in: Toronto.calendar) == Toronto.nextDay)
    }

    struct NextCase: Sendable, CustomTestStringConvertible {
        let hour: Int
        let minute: Int
        let second: Int
        let school: SchoolOfLaw
        let name: PrayerName
        let reads: String
        let tomorrow: Bool

        init(_ hour: Int, _ minute: Int, _ second: Int, _ school: SchoolOfLaw, _ name: PrayerName, _ reads: String,
             tomorrow: Bool = false) {
            (self.hour, self.minute, self.second) = (hour, minute, second)
            (self.school, self.name, self.reads, self.tomorrow) = (school, name, reads, tomorrow)
        }

        var testDescription: String { "\(hour):\(minute):\(second) \(school) → \(name) \(reads)" }
    }

    // A prayer whose time has begun is current, not next: "next" is the first start strictly after now.
    static let nextCases: [NextCase] = [
        NextCase(0, 0, 0, .maliki, .fajr, "6:04 AM"),
        NextCase(6, 3, 59, .maliki, .fajr, "6:04 AM"),
        NextCase(6, 4, 0, .maliki, .zuhr, "12:06 PM"),
        NextCase(7, 29, 0, .maliki, .zuhr, "12:06 PM"),
        NextCase(12, 6, 0, .shafii, .asr, "2:24 PM"),
        NextCase(14, 23, 59, .hanbali, .asr, "2:24 PM"),
        NextCase(14, 24, 0, .unsure, .maghrib, "4:43 PM"),
        NextCase(14, 24, 0, .hanafi, .asr, "3:01 PM"),
        NextCase(15, 0, 59, .hanafi, .asr, "3:01 PM"),
        NextCase(15, 1, 0, .hanafi, .maghrib, "4:43 PM"),
        NextCase(16, 43, 0, .maliki, .isha, "6:08 PM"),
        NextCase(18, 7, 59, .maliki, .isha, "6:08 PM"),
        NextCase(18, 8, 0, .maliki, .fajr, "6:05 AM", tomorrow: true),
    ]

    @Test("Next prayer at each boundary of the day", arguments: nextCases)
    func nextAtBoundaries(_ testCase: NextCase) throws {
        let now = Toronto.at(testCase.hour, testCase.minute, testCase.second)
        let next = try #require(schedule.next(after: now, school: testCase.school))
        #expect(next.name == testCase.name)
        #expect(clockText(next.time) == testCase.reads)
        #expect(next.date == (testCase.tomorrow ? Toronto.nextDay : Toronto.snapshotDay))
    }

    @Test("After the last ʿIshaʾ in the schedule there is no next prayer to show")
    func nothingPastTheLastDay() {
        #expect(schedule.next(after: Toronto.at(18, 7, on: Toronto.nextDay), school: .maliki) == nil)
        let empty = PrayerSchedule(days: [], calendar: Toronto.calendar)
        #expect(empty.next(after: Toronto.at(9, 0), school: .maliki) == nil)
    }

    @Test("Days are kept in date order with one entry per date")
    func daysAreOrderedAndUnique() throws {
        let first = try #require(
            PrayerDay(standard: Toronto.standard, hanafi: Toronto.hanafi, calendar: Toronto.calendar)
        )
        let second = try #require(
            PrayerDay(standard: Toronto.standardNext, hanafi: Toronto.hanafiNext, calendar: Toronto.calendar)
        )
        let shuffled = PrayerSchedule(days: [second, first, second], calendar: Toronto.calendar)
        #expect(shuffled.days.map(\.date) == [Toronto.snapshotDay, Toronto.nextDay])
        #expect(shuffled.day(for: CivilDate(year: 2026, month: 12, day: 1)) == nil)
    }
}
