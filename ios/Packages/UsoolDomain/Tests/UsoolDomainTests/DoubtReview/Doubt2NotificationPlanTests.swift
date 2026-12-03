import Foundation
import Testing
@testable import UsoolDomain

/// Toronto local times that stay put, except Maghrib: 17:00 on 1 Dec 2026, then one minute later each day. Real
/// prayer times drift like this for half the year: with Adhan Swift (ISNA), a plan made at the moment a Toronto
/// prayer begins holds 59 reminders for 967 of the 1,825 prayer starts in 2027.
struct LaterMaghribStub: DeviceCalculator {
    static let first = CivilDate(year: 2026, month: 12, day: 1)

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ hour: Int, _ minute: Int) -> Date { Toronto.calendar.instant(date, hour, minute) }
        let daysIn = date.daysSinceEpoch - Self.first.daysSinceEpoch
        return DeviceDayTimes(
            fajr: local(5, 0), sunrise: local(6, 30), zuhr: local(12, 0), asr: local(15, 0), asrHanafi: local(15, 40),
            maghrib: local(17, 0).addingTimeInterval(TimeInterval(60 * daysIn)), isha: local(18, 30)
        )
    }
}

/// Red tests from the second doubt review (prayer fix round). Each one is a defect for the owner to fix; never skip
/// or loosen it.
@Suite("Doubt review 2: reminder plan")
struct Doubt2NotificationPlanTests {
    /// QA NT-1 and PRD §7.2: 12 days × 5 prayers = 60. The plan keeps prayers in (now, now + 12 × 24 h], so when it
    /// is rebuilt just as a prayer begins (the user opens the app from that prayer's reminder, which is often the
    /// first open of the day) and that prayer is drifting later, its 12th start falls a few minutes past the end:
    /// 11 of it, 59 in all. `NotificationPlan.make`'s doc says "12 of each prayer whatever the clocks do".
    @Test("NT-1 doubt2: rebuilt as Maghrib begins, while Maghrib comes later each day, the plan still holds 60")
    func rebuiltAtAPrayerThatDriftsLater() {
        let first = LaterMaghribStub.first
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: LaterMaghribStub(), dates: CivilDate.window(from: first, days: 30),
            context: Toronto.context
        )
        // The Maghrib reminder fires at 17:00:00 and the app is open five seconds later.
        let now = Toronto.at(17, 0, 5, on: first)
        let plan = NotificationPlan.make(times: schedule, prefs: NotificationPrefs(school: .maliki), now: now)

        #expect(plan.count == 60, "\(plan.count) reminders")
        #expect(plan.filter { $0.prayer == .maghrib }.count == 12)
    }
}
