import Foundation
import Testing
import UserNotifications
@testable import UsoolPlatform

/// Red tests from the second doubt review (G1-09). Each one is a defect for the owner to fix; never skip or loosen it.
@Suite("Doubt review 2: reminder triggers")
struct Doubt2ReminderTriggerTests {
    /// The next instant Toronto's clocks go back (02:00 EDT becomes 01:00 EST), after the real now, so iOS reads the
    /// trigger as a future date.
    static func nextTorontoFallBack() -> Date? {
        let zone = Reminders.toronto.timeZone
        var after = Date()
        for _ in 0..<4 {
            guard let change = zone.nextDaylightSavingTimeTransition(after: after) else { return nil }
            if zone.secondsFromGMT(for: change) < zone.secondsFromGMT(for: change.addingTimeInterval(-1)) {
                return change
            }
            after = change
        }
        return nil
    }

    /// `ScheduledReminder` says that, built from the device calendar and zone, "both readings name the same instant,
    /// so either answer is right", and that "a reminder never fires before its prayer has begun". When the clocks go
    /// back, 01:00 to 02:00 happens twice; the components (zone name, no offset) can only name the first time, and
    /// `UNCalendarNotificationTrigger` reads them as the first, with the zone set or without it. A prayer in the
    /// second pass is reminded an hour early. Example: on a phone set to Toronto time, Dakar's ISNA Fajr on
    /// 7 Nov 2027 is 06:07 UTC, 01:07 EST; the reminder would say Fajr has begun at 01:07 EDT, an hour before it does.
    @Test("NT-5 doubt2: a reminder in the second pass of the repeated autumn hour fires on time, not an hour early")
    func repeatedHourSecondPass() throws {
        let change = try #require(Self.nextTorontoFallBack(), "Toronto has a fall-back change ahead")
        let secondPass = change.addingTimeInterval(30 * 60)
        let reminder = ScheduledReminder(
            ReminderRequest(identifier: "prayer.doubt2.fajr.1", title: "fajr", body: "1:30 AM", fireAt: secondPass,
                            playsSound: true),
            calendar: Reminders.toronto
        )
        let fires = UNCalendarNotificationTrigger(dateMatching: reminder.trigger, repeats: false).nextTriggerDate()
        let early = fires.map { secondPass.timeIntervalSince($0) / 60 } ?? .nan
        #expect(fires == secondPass, "fires \(early) min before the prayer's instant")
    }
}
