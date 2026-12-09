import Foundation
import Testing
@testable import UsoolDomain

/// Summer-like local times with Fajr and ʿIshaʾ inside 22:00 to 05:00.
struct SummerStub: DeviceCalculator {
    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ hour: Int, _ minute: Int) -> Date { Toronto.calendar.instant(date, hour, minute) }
        return DeviceDayTimes(
            fajr: local(3, 30), sunrise: local(5, 10), zuhr: local(13, 5), asr: local(17, 20),
            asrHanafi: local(18, 30), maghrib: local(21, 15), isha: local(22, 40)
        )
    }
}

/// Toronto local times that stay put, except Maghrib: 17:00 on 1 Dec 2026, then two minutes earlier each day, so
/// a 12-day window can hold 13 Maghribs.
struct EarlierMaghribStub: DeviceCalculator {
    static let first = CivilDate(year: 2026, month: 12, day: 1)

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ hour: Int, _ minute: Int) -> Date { Toronto.calendar.instant(date, hour, minute) }
        let daysIn = date.daysSinceEpoch - Self.first.daysSinceEpoch
        return DeviceDayTimes(
            fajr: local(5, 0), sunrise: local(6, 30), zuhr: local(12, 0), asr: local(15, 0), asrHanafi: local(15, 40),
            maghrib: local(17, 0).addingTimeInterval(TimeInterval(-120 * daysIn)), isha: local(18, 30)
        )
    }
}

func clock(_ text: String) -> ClockTime { ClockTime(text)! }

@Suite("Reminder plan")
struct NotificationPlanTests {
    /// 29 and 30 Nov from the API snapshot, the rest of the window from the device.
    func toronto(days: Int, device: some DeviceCalculator = StubCalculator()) -> PrayerSchedule {
        PrayerSchedule.build(
            api: Toronto.api, device: device,
            dates: CivilDate.window(from: Toronto.snapshotDay, days: days), context: Toronto.context
        )
    }

    func isChronological(_ plan: [PlannedNotification]) -> Bool {
        zip(plan, plan.dropFirst()).allSatisfy { $0.fireAt < $1.fireAt }
    }

    @Test("NT-1 12 days, every prayer on: exactly 60 reminders, in time order, none in the past")
    func twelveDaysGiveSixty() {
        let now = Toronto.at(0, 0)
        let plan = NotificationPlan.make(times: toronto(days: 12), prefs: NotificationPrefs(school: .maliki), now: now)
        #expect(plan.count == 60)
        #expect(isChronological(plan))
        #expect(plan.allSatisfy { $0.fireAt > now })
        #expect(Set(plan.map(\.id)).count == 60)
        #expect(plan.first?.prayer == .fajr)
        #expect(plan.first.map { clockText($0.fireAt) } == "6:04 AM")
        #expect(plan.last?.date == Toronto.snapshotDay.adding(days: 11))
        #expect(plan.last?.prayer == .isha)
    }

    @Test("NT-1 from mid-afternoon with 13 days of times: still exactly 60, starting at the next prayer")
    func midAfternoonStillSixty() {
        let now = Toronto.at(13, 0)
        let plan = NotificationPlan.make(times: toronto(days: 13), prefs: NotificationPrefs(school: .maliki), now: now)
        #expect(plan.count == 60)
        #expect(plan.allSatisfy { $0.fireAt > now })
        #expect(plan.first?.prayer == .asr)
        #expect(plan.first.map { clockText($0.fireAt) } == "2:24 PM")
        #expect(isChronological(plan))
    }

    @Test("Never more than 60, however many days of times there are")
    func cappedAtSixty() {
        let plan = NotificationPlan.make(
            times: toronto(days: 30), prefs: NotificationPrefs(school: .maliki), now: Toronto.at(0, 0)
        )
        #expect(plan.count == NotificationPlan.maxPending)
        #expect(NotificationPlan.maxPending == 60)
    }

    // ADR 007, PRD §7.2: the window is 12 days; turning prayers off or adding quiet hours leaves fewer reminders,
    // never reminders further ahead.
    @Test("NT-2 Fajr off with 30 days of times: 48 reminders, none more than 12 days ahead")
    func fajrOffStaysInTwelveDays() {
        let now = Toronto.at(0, 0)
        let prefs = NotificationPrefs(enabled: [.zuhr, .asr, .maghrib, .isha], school: .maliki)
        let plan = NotificationPlan.make(times: toronto(days: 30), prefs: prefs, now: now)
        #expect(plan.count == 48)
        #expect(plan.allSatisfy { $0.fireAt <= now.addingTimeInterval(12 * 86_400) })
        #expect(plan.last?.date == Toronto.snapshotDay.adding(days: 11))
        #expect(NotificationPlan.windowDays == 12)
    }

    @Test("NT-2 quiet hours with 30 days of times: 3 reminders a day for 12 days, not 60 reaching further")
    func quietHoursStayInTwelveDays() {
        let quiet = QuietHours(start: clock("22:00"), end: clock("05:00"))
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: SummerStub(),
            dates: CivilDate.window(from: Toronto.snapshotDay, days: 30), context: Toronto.context
        )
        let plan = NotificationPlan.make(
            times: schedule, prefs: NotificationPrefs(quietHours: quiet, school: .maliki), now: Toronto.at(0, 0)
        )
        #expect(plan.count == 36)
        #expect(plan.last?.date == Toronto.snapshotDay.adding(days: 11))
    }

    @Test("At the instant a prayer begins it is not reminded: Zuhr alone gives the next 12, the last 12 × 24 h on",
          arguments: [(11, 59), (12, 0)])
    func windowEdges(hour: Int, minute: Int) {
        let first = CivilDate(year: 2026, month: 12, day: 1)
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: StubCalculator(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        let now = Toronto.at(hour, minute, on: first)
        let plan = NotificationPlan.make(
            times: schedule, prefs: NotificationPrefs(enabled: [.zuhr], school: .maliki), now: now
        )
        // At 11:59, today's Zuhr (12:00) to the 12th; at 12:00 exactly, today's has begun, so the 2nd to the 13th,
        // whose Zuhr is exactly 12 × 24 hours after now.
        let startDay = minute == 0 ? first.adding(days: 1) : first
        #expect(plan.map(\.date) == CivilDate.window(from: startDay, days: 12))
        if minute == 0 {
            #expect(plan.last?.fireAt == now.addingTimeInterval(12 * 86_400))
        }
    }

    @Test("Never more than 60 inside the window either: when Maghrib comes earlier each day, the 61st waits")
    func capInsideTheWindow() {
        let first = EarlierMaghribStub.first
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: EarlierMaghribStub(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        let now = Toronto.at(16, 59, on: first)
        let plan = NotificationPlan.make(times: schedule, prefs: NotificationPrefs(school: .maliki), now: now)
        // 1 Dec 17:00 to 13 Dec 16:36 holds 13 Maghribs, so 61 prayers begin in the 12 days.
        #expect(plan.count == 60)
        #expect(plan.last?.prayer == .asr)
        #expect(plan.last?.date == first.adding(days: 12))
        #expect(plan.filter { $0.prayer == .maghrib }.count == 12)
    }

    @Test("NT-5 across the autumn clock change the window is still 12 days of sun: 12 Fajr reminders, not 13")
    func windowAcrossFallBack() {
        let first = CivilDate(year: 2027, month: 11, day: 1)
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: SolarStub(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        // 05:45 EDT, half an hour before Fajr (10:15 UTC every day: 06:15 EDT, then 05:15 EST from 7 Nov).
        let now = Toronto.calendar.instant(first, 5, 45)
        let plan = NotificationPlan.make(
            times: schedule, prefs: NotificationPrefs(enabled: [.fajr], school: .maliki), now: now
        )
        #expect(plan.count == 12)
        #expect(plan.map(\.date) == CivilDate.window(from: first, days: 12))
        #expect(plan.first?.fireComponents.hour == 6)
        #expect(plan.last?.fireComponents.hour == 5)
    }

    @Test("A prayer whose time has just begun is not reminded again")
    func beganAlready() {
        let plan = NotificationPlan.make(
            times: toronto(days: 2), prefs: NotificationPrefs(school: .maliki), now: Toronto.at(6, 4)
        )
        #expect(plan.first?.prayer == .zuhr)
        #expect(plan.count == 9)
    }

    @Test("NT-2 Fajr off and quiet hours 22:00 to 05:00: no Fajr, nothing inside quiet hours")
    func fajrOffAndQuietHours() {
        let quiet = QuietHours(start: clock("22:00"), end: clock("05:00"))
        let prefs = NotificationPrefs(
            enabled: [.zuhr, .asr, .maghrib, .isha], quietHours: quiet, school: .maliki
        )
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: SummerStub(),
            dates: CivilDate.window(from: Toronto.snapshotDay, days: 12), context: Toronto.context
        )
        let plan = NotificationPlan.make(times: schedule, prefs: prefs, now: Toronto.at(0, 0))
        #expect(!plan.contains { $0.prayer == .fajr })
        #expect(!plan.contains { quiet.contains(ClockTime.of($0.fireAt, in: Toronto.calendar)) })
        // ʿIshaʾ at 22:40 is inside quiet hours, so each day keeps Zuhr, ʿAsr and Maghrib.
        #expect(plan.count == 36)
        #expect(Set(plan.map(\.prayer)) == [.zuhr, .asr, .maghrib])
    }

    struct QuietCase: Sendable, CustomTestStringConvertible {
        let start: String
        let end: String
        let clock: String
        let quiet: Bool
        var testDescription: String { "\(clock) in \(start) to \(end): \(quiet)" }
    }

    @Test("Quiet hours include their start, exclude their end, and may cross midnight", arguments: [
        QuietCase(start: "22:00", end: "05:00", clock: "21:59", quiet: false),
        QuietCase(start: "22:00", end: "05:00", clock: "22:00", quiet: true),
        QuietCase(start: "22:00", end: "05:00", clock: "23:59", quiet: true),
        QuietCase(start: "22:00", end: "05:00", clock: "00:00", quiet: true),
        QuietCase(start: "22:00", end: "05:00", clock: "04:59", quiet: true),
        QuietCase(start: "22:00", end: "05:00", clock: "05:00", quiet: false),
        QuietCase(start: "13:00", end: "15:00", clock: "12:59", quiet: false),
        QuietCase(start: "13:00", end: "15:00", clock: "13:00", quiet: true),
        QuietCase(start: "13:00", end: "15:00", clock: "15:00", quiet: false),
        QuietCase(start: "06:00", end: "06:00", clock: "06:00", quiet: false),
    ])
    func quietHoursBoundaries(_ testCase: QuietCase) {
        let quiet = QuietHours(start: clock(testCase.start), end: clock(testCase.end))
        #expect(quiet.contains(clock(testCase.clock)) == testCase.quiet)
    }

    @Test("Hanafi users are reminded at Hanafi ʿAsr, everyone else at the standard time", arguments: [
        (SchoolOfLaw.hanafi, "3:01 PM"), (SchoolOfLaw.shafii, "2:24 PM"),
    ])
    func asrBySchool(school: SchoolOfLaw, reads: String) {
        let plan = NotificationPlan.make(
            times: toronto(days: 1), prefs: NotificationPrefs(enabled: [.asr], school: school), now: Toronto.at(0, 0)
        )
        #expect(plan.map { clockText($0.fireAt) } == [reads])
    }

    @Test("Every prayer off gives no reminders")
    func allOff() {
        let plan = NotificationPlan.make(
            times: toronto(days: 12), prefs: NotificationPrefs(enabled: [], school: .maliki), now: Toronto.at(0, 0)
        )
        #expect(plan.isEmpty)
    }

    @Test("The same inputs give the same plan, ids included, so an unchanged plan needs no changes")
    func deterministic() {
        let quiet = QuietHours(start: clock("22:00"), end: clock("05:00"))
        let prefs = NotificationPrefs(quietHours: quiet, school: .hanafi)
        let first = NotificationPlan.make(times: toronto(days: 12), prefs: prefs, now: Toronto.at(9, 0))
        let second = NotificationPlan.make(times: toronto(days: 12), prefs: prefs, now: Toronto.at(9, 0))
        #expect(first == second)
        #expect(first.first?.id == "prayer.2026-11-29.zuhr.\(Int(Toronto.at(12, 6).timeIntervalSince1970))")
    }

    @Test("NT-5 across a DST change each reminder fires at its own day's local time", arguments: [
        DaylightSavingAndZoneTests.transitions[0], DaylightSavingAndZoneTests.transitions[1],
    ])
    func dstLocalFireTimes(_ transition: DaylightSavingAndZoneTests.Transition) throws {
        let schedule = PrayerSchedule.build(
            api: apiTimes(transition.rows), device: StubCalculator(),
            dates: CivilDate.window(from: transition.first, days: 5), context: Toronto.context
        )
        let midnight = Toronto.calendar.instant(transition.first, 0, 0)
        let plan = NotificationPlan.make(times: schedule, prefs: NotificationPrefs(school: .maliki), now: midnight)
        #expect(plan.count == 25)
        for (row, reminders) in zip(transition.rows, stride(from: 0, to: 25, by: 5).map { plan[$0..<$0 + 5] }) {
            let cells = row.split(separator: " ").map(String.init)
            let expected = [cells[1], cells[3], cells[4], cells[6], cells[7]]
            let local = reminders.map { reminder in
                String(format: "%02d:%02d", reminder.fireComponents.hour ?? -1, reminder.fireComponents.minute ?? -1)
            }
            #expect(local == expected, "\(cells[0])")
            #expect(reminders.allSatisfy { $0.date.description == cells[0] })
        }
        for reminder in plan {
            #expect(reminder.fireComponents.timeZone?.identifier == "America/Toronto")
            #expect(Toronto.calendar.date(from: reminder.fireComponents) == reminder.fireAt)
        }
    }

    @Test("NT-5 device times across the spring change keep their instants; the local hour moves on")
    func dstDeviceTimes() throws {
        let first = CivilDate(year: 2027, month: 3, day: 13)
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: SolarStub(), dates: CivilDate.window(from: first, days: 2),
            context: Toronto.context
        )
        let plan = NotificationPlan.make(
            times: schedule, prefs: NotificationPrefs(enabled: [.zuhr], school: .maliki),
            now: Toronto.calendar.instant(first, 0, 0)
        )
        #expect(plan.map(\.fireComponents.hour) == [12, 13])
        #expect(plan[1].fireAt.timeIntervalSince(plan[0].fireAt) == 86_400)
    }
}
