import Foundation
import Testing
import UserNotifications
@testable import UsoolPlatform

/// An instant in 2027, given on the UTC clock.
private func utc(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    Reminders.calendar("UTC").date(
        from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute, second: second)
    )!
}

/// When clocks go back, one local hour happens twice (Toronto, 7 Nov 2027: 01:00 to 02:00 EDT, then again EST).
/// A zone name with no offset can only name the first pass, so a reminder in the second pass is named in the fixed
/// offset of its own instant, which has one 01:30 only. Everything else keeps the device's zone.
@Suite("G1-09 triggers in the hour a clock change repeats or skips")
struct RepeatedHourTriggerTests {
    static func reminder(at instant: Date, calendar: Calendar = Reminders.toronto) -> ScheduledReminder {
        ScheduledReminder(
            ReminderRequest(identifier: "prayer.2027-11-07.fajr.1", title: "fajr", body: "1:30 AM", fireAt: instant,
                            playsSound: true),
            calendar: calendar
        )
    }

    /// The instant the components name, read in the calendar and zone they carry.
    static func named(by trigger: DateComponents) -> Date? {
        guard var calendar = trigger.calendar, let zone = trigger.timeZone else { return nil }
        calendar.timeZone = zone
        return calendar.date(from: trigger)
    }

    static func clock(_ trigger: DateComponents) -> [Int?] {
        [trigger.month, trigger.day, trigger.hour, trigger.minute, trigger.second]
    }

    // Toronto's 2027 change: 06:00 UTC is 02:00 EDT becoming 01:00 EST.

    @Test("NT-5 the first pass of the repeated hour (EDT) keeps the device's zone", arguments: [
        utc(11, 7, 5, 0), utc(11, 7, 5, 30), utc(11, 7, 5, 59, 59),
    ])
    func firstPass(_ instant: Date) {
        let trigger = Self.reminder(at: instant).trigger
        #expect(trigger.timeZone?.identifier == "America/Toronto")
        #expect(trigger.hour == 1)
        #expect(Self.named(by: trigger) == instant)
        #expect(Reminders.toronto.date(from: trigger) == instant)
    }

    @Test("NT-5 the second pass of the repeated hour (EST) is named at the fixed offset of its instant", arguments: [
        utc(11, 7, 6, 0), utc(11, 7, 6, 30), utc(11, 7, 6, 59, 59),
    ])
    func secondPass(_ instant: Date) throws {
        let trigger = Self.reminder(at: instant).trigger
        let zone = try #require(trigger.timeZone)
        #expect(zone.secondsFromGMT(for: instant) == -5 * 3_600)
        #expect(zone.nextDaylightSavingTimeTransition(after: instant) == nil)
        #expect(trigger.calendar?.identifier == .gregorian)
        let local = Reminders.toronto.dateComponents([.month, .day, .hour, .minute, .second], from: instant)
        #expect(Self.clock(trigger) == [11, 7, 1, local.minute, local.second])
        #expect(Self.named(by: trigger) == instant)
    }

    @Test("NT-5 the hour after the repeated one (02:00 EST) is back in the device's zone")
    func hourAfter() {
        let instant = utc(11, 7, 7, 0)
        let trigger = Self.reminder(at: instant).trigger
        #expect(trigger.timeZone?.identifier == "America/Toronto")
        #expect(Self.clock(trigger) == [11, 7, 2, 0, 0])
        #expect(Self.named(by: trigger) == instant)
    }

    @Test("NT-5 around the skipped spring hour every instant keeps the device's zone and its own clock", arguments: [
        (utc(3, 14, 6, 59), 1, 59), (utc(3, 14, 7, 0), 3, 0), (utc(3, 14, 7, 30), 3, 30),
    ])
    func skippedSpringHour(_ instant: Date, hour: Int, minute: Int) {
        let trigger = Self.reminder(at: instant).trigger
        #expect(trigger.timeZone?.identifier == "America/Toronto")
        #expect([trigger.hour, trigger.minute] == [hour, minute])
        #expect(Self.named(by: trigger) == instant)
    }

    @Test("NT-5 a phone on Toronto time reminding Dakar's Fajr in the second pass names it at -05:00")
    func placeZoneDiffersFromDevice() throws {
        let dakar = Reminders.calendar("Africa/Dakar")
        let day = try #require(AdhanPrayerCalculator().day(
            on: DateComponents(year: 2027, month: 11, day: 7), latitude: 14.6928, longitude: -17.4467,
            timeZone: dakar.timeZone, method: .isna
        ))
        try #require(day.fajr >= utc(11, 7, 6, 0) && day.fajr < utc(11, 7, 7, 0))
        let trigger = Self.reminder(at: day.fajr).trigger
        #expect(trigger.timeZone?.secondsFromGMT(for: day.fajr) == -5 * 3_600)
        #expect(trigger.hour == 1)
        #expect(Self.named(by: trigger) == day.fajr)
    }

    @Test("NT-5 a phone on London time reminding Dubai's Fajr in London's second pass names it at +00:00")
    func londonDevice() throws {
        let london = Reminders.calendar("Europe/London")
        let dubai = Reminders.calendar("Asia/Dubai")
        // London goes back at 01:00 UTC on 31 Oct 2027 (02:00 BST becomes 01:00 GMT).
        let day = try #require(AdhanPrayerCalculator().day(
            on: DateComponents(year: 2027, month: 10, day: 31), latitude: 25.2048, longitude: 55.2708,
            timeZone: dubai.timeZone, method: .ummAlQura
        ))
        try #require(day.fajr >= utc(10, 31, 1, 0) && day.fajr < utc(10, 31, 2, 0))
        let trigger = Self.reminder(at: day.fajr, calendar: london).trigger
        #expect(trigger.timeZone?.secondsFromGMT(for: day.fajr) == 0)
        #expect(trigger.timeZone?.identifier != "Europe/London")
        #expect(trigger.hour == 1)
        #expect(Self.named(by: trigger) == day.fajr)
    }

    @Test("A phone on a Hijri calendar keeps that calendar in the second pass, at the fixed offset")
    func hijriSecondPass() {
        let instant = utc(11, 7, 6, 30)
        let hijri = Reminders.calendar("America/Toronto", .islamicUmmAlQura)
        let trigger = Self.reminder(at: instant, calendar: hijri).trigger
        #expect(trigger.calendar?.identifier == .islamicUmmAlQura)
        #expect(trigger.timeZone?.secondsFromGMT(for: instant) == -5 * 3_600)
        #expect(Self.named(by: trigger) == instant)
    }

    @Test("The two passes at 01:30 have different signatures; the same pass always has the same one")
    func signatures() {
        let first = Self.reminder(at: utc(11, 7, 5, 30))
        let second = Self.reminder(at: utc(11, 7, 6, 30))
        #expect(first.signature != second.signature)
        #expect(Self.reminder(at: utc(11, 7, 6, 30)).signature == second.signature)
        #expect(first.signature == ScheduledReminder(
            ReminderRequest(identifier: "prayer.2027-11-07.fajr.1", title: "fajr", body: "1:30 AM",
                            fireAt: utc(11, 7, 5, 30), playsSound: true),
            calendar: Reminders.toronto
        ).signature)
    }

    @Test("NT-3 a plan with a second-pass reminder applied twice makes no changes the second time")
    func noChurnAcrossTheRepeatedHour() async throws {
        let now = Reminders.toronto.date(from: DateComponents(year: 2027, month: 11, day: 1))!
        let dakar = Reminders.Place(latitude: 14.6928, longitude: -17.4467, zone: Reminders.calendar("Africa/Dakar"))
        let plan = Array(Reminders.plan(at: dakar, from: DateComponents(year: 2027, month: 11, day: 1), days: 14,
                                        after: now).prefix(60))
        let center = RecordingNotificationCenter()
        let scheduler = NotificationScheduler(center: center)
        _ = await scheduler.apply(plan, optedIn: true, now: now, calendar: Reminders.toronto)
        let repeated = utc(11, 7, 6, 0)..<utc(11, 7, 7, 0)
        let scheduled = await center.scheduled
        let secondPass = try #require(scheduled.first { repeated.contains($0.fireAt) })
        #expect(secondPass.trigger.timeZone?.secondsFromGMT(for: secondPass.fireAt) == -5 * 3_600)
        #expect(Self.named(by: secondPass.trigger) == secondPass.fireAt)
        await center.resetCalls()
        let again = await scheduler.apply(plan, optedIn: true, now: now, calendar: Reminders.toronto)
        #expect(await center.calls == [.pending])
        #expect(again.diff.kept.count == 60)
    }
}

/// The same cases read by `UNCalendarNotificationTrigger` itself. It only answers for future dates, so these use the
/// next real clock change after today rather than a fixed one.
@Suite("G1-09 UNCalendarNotificationTrigger fires each reminder at its instant across clock changes")
struct RepeatedHourSystemTriggerTests {
    /// The next change in `zone` after now that sets clocks back (`back`) or forward.
    static func nextChange(in zone: TimeZone, back: Bool) -> Date? {
        var after = Date()
        for _ in 0..<4 {
            guard let change = zone.nextDaylightSavingTimeTransition(after: after) else { return nil }
            let goesBack = zone.secondsFromGMT(for: change) < zone.secondsFromGMT(for: change.addingTimeInterval(-1))
            if goesBack == back {
                return change
            }
            after = change
        }
        return nil
    }

    func fires(_ instant: Date, on calendar: Calendar) -> Date? {
        let reminder = ScheduledReminder(
            ReminderRequest(identifier: "prayer.system.1", title: "t", body: "b", fireAt: instant, playsSound: true),
            calendar: calendar
        )
        return UNCalendarNotificationTrigger(dateMatching: reminder.trigger, repeats: false).nextTriggerDate()
    }

    @Test("NT-5 Toronto going back: half an hour before, both passes and the hour after fire on time",
          arguments: [-1_800.0, 0, 1_800, 3_599, 3_600])
    func torontoFallBack(_ offset: TimeInterval) throws {
        let change = try #require(Self.nextChange(in: Reminders.toronto.timeZone, back: true))
        let instant = change.addingTimeInterval(offset)
        #expect(fires(instant, on: Reminders.toronto) == instant)
    }

    @Test("NT-5 Toronto going forward: the minute before and the times after the skipped hour fire on time",
          arguments: [-60.0, 0, 1_800])
    func torontoSpringForward(_ offset: TimeInterval) throws {
        let change = try #require(Self.nextChange(in: Reminders.toronto.timeZone, back: false))
        let instant = change.addingTimeInterval(offset)
        #expect(fires(instant, on: Reminders.toronto) == instant)
    }

    @Test("NT-5 a phone on London time: a reminder in the second pass of London's repeated hour fires on time")
    func londonFallBack() throws {
        let london = Reminders.calendar("Europe/London")
        let change = try #require(Self.nextChange(in: london.timeZone, back: true))
        let instant = change.addingTimeInterval(1_800)
        #expect(fires(instant, on: london) == instant)
    }
}
