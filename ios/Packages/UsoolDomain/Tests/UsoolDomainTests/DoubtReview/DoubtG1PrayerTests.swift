import Foundation
import Testing
@testable import UsoolDomain

/// Anchorage (61.2181, -149.9003) on any June 2027 day, as the vendored Adhan Swift 1.5.0 gives 21 June with ISNA:
/// Fajr 03:41, sunrise 04:20, Zuhr 14:02, ʿAsr 18:46, Hanafi ʿAsr 20:07, Maghrib 23:43, and ʿIshaʾ 00:22 the next
/// morning (the seventh-of-the-night rule). Yellowknife (00:13), Whitehorse (00:18) and Reykjavik (Maghrib 00:04,
/// ʿIshaʾ 00:28) have the same shape in June.
struct AnchorageJuneStub: DeviceCalculator {
    static let calendar = Calendar.gregorian("America/Anchorage")

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ day: CivilDate, _ hour: Int, _ minute: Int) -> Date { Self.calendar.instant(day, hour, minute) }
        return DeviceDayTimes(
            fajr: local(date, 3, 41), sunrise: local(date, 4, 20), zuhr: local(date, 14, 2), asr: local(date, 18, 46),
            asrHanafi: local(date, 20, 7), maghrib: local(date, 23, 43), isha: local(date.adding(days: 1), 0, 22)
        )
    }
}

/// Red tests from the G1-01 to G1-08 doubt review. Each one is a defect for the owner to fix; never skip or loosen it.
@Suite("Doubt review G1 prayer")
struct DoubtG1PrayerTests {
    /// ARCHITECTURE §5.1 builds the window as [today … today+29] and `NotificationPlan.make` asks for "12 days from
    /// today". Where ʿIshaʾ falls after local midnight, the ʿIshaʾ that belongs to yesterday is still to come after
    /// 00:00, but a window that starts today does not hold yesterday, so PR-4's "next prayer unchanged across
    /// midnight" breaks: at 00:10 the app says Fajr 03:41 and the plan drops the 00:22 ʿIshaʾ reminder.
    @Test("PR-4 doubt: after midnight, yesterday's ʿIshaʾ that has not begun yet is still next (Anchorage, June)")
    func yesterdaysIshaAfterMidnightIsStillNext() throws {
        let calendar = AnchorageJuneStub.calendar
        let today = CivilDate(year: 2027, month: 6, day: 22)
        let context = PrayerContext(
            place: PrayerPlace(latitude: 61.2181, longitude: -149.9003), method: .isna, calendar: calendar
        )
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: AnchorageJuneStub(), dates: CivilDate.window(from: today, days: 12),
            context: context
        )
        let now = calendar.instant(today, 0, 10)

        let next = try #require(schedule.next(after: now, school: .maliki))
        #expect(next.name == .isha, "next is \(next.name) at \(clockText(next.time, in: calendar))")
        #expect(next.time == calendar.instant(today, 0, 22))

        let plan = NotificationPlan.make(times: schedule, prefs: NotificationPrefs(school: .maliki), now: now)
        #expect(plan.first?.prayer == .isha, "first reminder is \(String(describing: plan.first?.prayer))")
    }
}
