import Foundation
import Testing
@testable import UsoolDomain

/// G3-10: the prayer whose time is in progress, for the "pray now" bridge at the end of the walkthrough (10
/// Onboarding §3.1). A prayer's time runs from its start to the next prayer's (Fajr to sunrise); after local midnight
/// nothing is offered, because the ticks have moved on to the new day.
@Suite("Prayer in progress")
struct InProgressTests {
    let schedule = Toronto.twoDaySchedule()

    private func day() throws -> PrayerDay { try #require(schedule.day(for: Toronto.snapshotDay)) }
    private let minute: TimeInterval = 60

    @Test func eachPrayerIsInProgressFromItsStartUntilTheNextBegins() throws {
        let day = try day()
        let cases: [(Date, PrayerName?)] = [
            (day.fajr.addingTimeInterval(minute), .fajr),
            (day.sunrise.addingTimeInterval(-minute), .fajr),
            (day.sunrise.addingTimeInterval(minute), nil),
            (day.zuhr.addingTimeInterval(-minute), nil),
            (day.zuhr.addingTimeInterval(minute), .zuhr),
            (day.asr.addingTimeInterval(minute), .asr),
            (day.maghrib.addingTimeInterval(-minute), .asr),
            (day.maghrib.addingTimeInterval(minute), .maghrib),
            (day.isha.addingTimeInterval(minute), .isha),
            (Toronto.at(23, 59), .isha),
        ]
        for (now, expected) in cases {
            #expect(schedule.inProgress(at: now, school: .shafii)?.name == expected, "\(clockText(now))")
        }
    }

    @Test func forHanafisZuhrRunsUntilTheHanafiAsr() throws {
        let day = try day()
        let between = day.asr.addingTimeInterval(minute)
        #expect(between < day.asrHanafi)
        #expect(schedule.inProgress(at: between, school: .hanafi)?.name == .zuhr)
        #expect(schedule.inProgress(at: day.asrHanafi.addingTimeInterval(minute), school: .hanafi)?.name == .asr)
    }

    @Test func afterMidnightBeforeFajrNothingIsOffered() throws {
        let nextDay = try #require(schedule.day(for: Toronto.snapshotDay.adding(days: 1)))
        let early = nextDay.fajr.addingTimeInterval(-30 * minute)
        #expect(schedule.inProgress(at: early, school: .shafii) == nil)
    }

    @Test func theOfferedPrayerBelongsToTodaysCivilDay() throws {
        let now = try day().asr.addingTimeInterval(minute)
        #expect(schedule.inProgress(at: now, school: .shafii)?.date == Toronto.snapshotDay)
    }
}
