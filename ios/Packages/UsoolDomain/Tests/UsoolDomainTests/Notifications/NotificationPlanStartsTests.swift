import Foundation
import Testing
@testable import UsoolDomain

/// Toronto local times that move a fixed number of seconds a day from 1 Dec 2026, Fajr earlier and the rest later,
/// as real prayer times move for much of the year (faster than Toronto's, so every rebuild meets the drift).
struct DriftingStub: DeviceCalculator {
    static let first = CivilDate(year: 2026, month: 12, day: 1)
    /// Seconds each prayer moves per day.
    static let drift: [PrayerName: Int] = [.fajr: -90, .zuhr: 20, .asr: 60, .maghrib: 90, .isha: 120]

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        let daysIn = date.daysSinceEpoch - Self.first.daysSinceEpoch
        func local(_ hour: Int, _ minute: Int, moving name: PrayerName? = nil) -> Date {
            let seconds = name.flatMap { Self.drift[$0] } ?? 0
            return Toronto.calendar.instant(date, hour, minute).addingTimeInterval(TimeInterval(seconds * daysIn))
        }
        return DeviceDayTimes(
            fajr: local(5, 0, moving: .fajr), sunrise: local(6, 30), zuhr: local(12, 0, moving: .zuhr),
            asr: local(15, 0, moving: .asr), asrHanafi: local(15, 40, moving: .asr),
            maghrib: local(17, 0, moving: .maghrib), isha: local(18, 30, moving: .isha)
        )
    }
}

/// ADR 007 and PRD §7.2 count 12 days × 5 prayers: the next 12 starts of each prayer after `now`.
@Suite("Reminder plan: the next 12 starts of each prayer")
struct NotificationPlanStartsTests {
    func count(_ plan: [PlannedNotification], _ name: PrayerName) -> Int {
        plan.filter { $0.prayer == name }.count
    }

    /// What is wrong with one plan, or nil when it holds 60, 12 of each, in time order and all after `now`.
    func problem(_ plan: [PlannedNotification], now: Date) -> String? {
        let perPrayer = PrayerName.allCases.map { count(plan, $0) }
        guard plan.count == 60, perPrayer.allSatisfy({ $0 == 12 }),
              plan.allSatisfy({ $0.fireAt > now }),
              zip(plan, plan.dropFirst()).allSatisfy({ $0.fireAt < $1.fireAt }),
              Set(plan.map(\.id)).count == plan.count else {
            return "\(plan.count) reminders, \(perPrayer) per prayer"
        }
        return nil
    }

    @Test("NT-1 rebuilt just before, at and just after every prayer's start while times drift: always 60, 12 of each",
          arguments: [SchoolOfLaw.maliki, .hanafi])
    func rebuiltAroundEveryStart(school: SchoolOfLaw) throws {
        let first = DriftingStub.first
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: DriftingStub(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        var problems: [String] = []
        for offset in 0..<14 {
            let day = try #require(schedule.day(for: first.adding(days: offset)))
            for start in day.prayers(for: school) {
                for seconds in [-1.0, 0, 5] {
                    let now = start.time.addingTimeInterval(seconds)
                    let prefs = NotificationPrefs(school: school)
                    let plan = NotificationPlan.make(times: schedule, prefs: prefs, now: now)
                    if let problem = problem(plan, now: now) {
                        problems.append("\(start.date) \(start.name.rawValue) \(seconds) s: \(problem)")
                    }
                }
            }
        }
        let wrong = problems.count
        #expect(wrong == 0, "first: \(problems.prefix(3))")
    }

    @Test("NT-5 across the autumn clock change, prayers at the same local time each day still give 12 of each")
    func fixedLocalTimesAcrossFallBack() {
        let first = CivilDate(year: 2027, month: 11, day: 1)
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        // Fajr (05:00 EDT) began five seconds ago; the 12th Fajr from here is 05:00 EST on 13 Nov, 289 hours on.
        let now = Toronto.at(5, 0, 5, on: first)
        let plan = NotificationPlan.make(times: schedule, prefs: NotificationPrefs(school: .maliki), now: now)
        #expect(plan.count == 60)
        let fajr = plan.filter { $0.prayer == .fajr }
        #expect(fajr.map(\.date) == CivilDate.window(from: first.adding(days: 1), days: 12))
        #expect(fajr.allSatisfy { $0.fireComponents.hour == 5 && $0.fireComponents.minute == 0 })
        #expect(plan.allSatisfy { $0.fireAt > now })
    }

    @Test("NT-2 a day with no times leaves one fewer of each prayer, never one from past the 12th day")
    func dayWithoutTimes() {
        let first = CivilDate(year: 2026, month: 12, day: 1)
        let gap = first.adding(days: 4)
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(noSun: [gap]),
            dates: CivilDate.window(from: first, days: 30), context: Toronto.context
        )
        let plan = NotificationPlan.make(
            times: schedule, prefs: NotificationPrefs(school: .maliki), now: Toronto.at(0, 0, on: first)
        )
        #expect(schedule.unavailable == [gap])
        #expect(plan.count == 55)
        #expect(PrayerName.allCases.map { count(plan, $0) } == [11, 11, 11, 11, 11])
        #expect(!plan.contains { $0.date == gap })
        #expect(plan.last?.date == first.adding(days: 11))
    }

    @Test("NT-2 quiet hours skip a prayer's start without reaching for a 13th, even while it drifts later")
    func quietHoursWithDrift() {
        let first = DriftingStub.first
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: DriftingStub(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        // ʿIshaʾ began at 18:30 on 1 Dec and comes two minutes later each day: 18:32 and 18:34 (2 and 3 Dec) are
        // quiet, 18:36 to 18:54 (4 to 13 Dec) are not, and 18:56 on 14 Dec is the 13th start, so it stays out.
        let quiet = QuietHours(start: clock("18:00"), end: clock("18:35"))
        let now = Toronto.at(18, 30, 0, on: first)
        let plan = NotificationPlan.make(
            times: schedule, prefs: NotificationPrefs(enabled: [.isha], quietHours: quiet, school: .maliki), now: now
        )
        #expect(plan.map(\.date) == CivilDate.window(from: first.adding(days: 3), days: 10))
        #expect(plan.map { clockText($0.fireAt) }.first == "6:36 PM")
        #expect(plan.map { clockText($0.fireAt) }.last == "6:54 PM")
    }
}
