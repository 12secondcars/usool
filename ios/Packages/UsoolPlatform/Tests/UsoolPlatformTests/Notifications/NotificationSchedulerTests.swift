import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G1-09 NotificationScheduler applies only the difference")
struct NotificationSchedulerTests {
    func scheduled(_ plan: [ReminderRequest], on center: RecordingNotificationCenter,
                   calendar: Calendar = Reminders.toronto) async -> NotificationScheduler {
        let scheduler = NotificationScheduler(center: center)
        _ = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: calendar)
        await center.resetCalls()
        return scheduler
    }

    @Test("NT-3 unchanged prefs: applying the same plan again makes zero add and zero remove calls")
    func noChurn() async {
        let center = RecordingNotificationCenter()
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let scheduler = await scheduled(plan, on: center)
        let outcome = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        let calls = await center.calls
        #expect(Reminders.adds(calls).isEmpty)
        #expect(Reminders.removes(calls).isEmpty)
        #expect(calls == [.pending])
        #expect(outcome.diff.kept.count == 60)
        #expect(outcome.scheduled.map(\.identifier) == plan.map(\.identifier))
    }

    @Test("NT-4 location change: every pending Toronto reminder is replaced by Vancouver's")
    func locationChangeReplacesAll() async {
        let center = RecordingNotificationCenter()
        let torontoPlan = Reminders.sixty(at: Reminders.torontoPlace)
        let scheduler = await scheduled(torontoPlan, on: center)
        let vancouverPlan = Reminders.sixty(at: Reminders.vancouverPlace)
        let outcome = await scheduler.apply(
            vancouverPlan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto
        )
        let calls = await center.calls
        #expect(Set(Reminders.removes(calls).joined()) == Set(torontoPlan.map(\.identifier)))
        #expect(Reminders.adds(calls) == vancouverPlan.map(\.identifier))
        #expect(outcome.diff.kept.isEmpty)
        let pending = await center.pendingIdentifiers
        #expect(pending == Set(vancouverPlan.map(\.identifier)))
        #expect(pending.isDisjoint(with: torontoPlan.map(\.identifier)))
        #expect(await center.peakPendingCount <= 60)
    }

    @Test("Removals go in before additions, so pending never passes 60 even during a full replacement")
    func removeBeforeAdd() async throws {
        let center = RecordingNotificationCenter()
        let scheduler = await scheduled(Reminders.sixty(at: Reminders.torontoPlace), on: center)
        _ = await scheduler.apply(
            Reminders.sixty(at: Reminders.vancouverPlace), optedIn: true, now: Reminders.now,
            calendar: Reminders.toronto
        )
        let calls = await center.calls
        let firstAdd = try #require(calls.firstIndex { if case .add = $0 { true } else { false } })
        let lastRemove = try #require(calls.lastIndex { if case .remove = $0 { true } else { false } })
        #expect(lastRemove < firstAdd)
        #expect(await center.peakPendingCount == 60)
    }

    @Test("Without the user's opt-in nothing is requested, whatever the plan says")
    func optInRequired() async {
        let center = RecordingNotificationCenter()
        let scheduler = NotificationScheduler(center: center)
        let outcome = await scheduler.apply(
            Reminders.sixty(at: Reminders.torontoPlace), optedIn: false, now: Reminders.now,
            calendar: Reminders.toronto
        )
        #expect(Reminders.adds(await center.calls).isEmpty)
        #expect(outcome.scheduled.isEmpty)
        #expect(outcome.diff.skipped.count == 60)
        #expect(outcome.diff.skipped.allSatisfy { $0.reason == .remindersOff })
    }

    @Test("Turning reminders off removes every pending prayer reminder")
    func optOutRemoves() async {
        let center = RecordingNotificationCenter()
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let scheduler = await scheduled(plan, on: center)
        _ = await scheduler.apply(plan, optedIn: false, now: Reminders.now, calendar: Reminders.toronto)
        let calls = await center.calls
        #expect(Reminders.adds(calls).isEmpty)
        #expect(Set(Reminders.removes(calls).joined()) == Set(plan.map(\.identifier)))
        #expect(await center.pendingIdentifiers.isEmpty)
    }

    @Test("Never more than 60: from 63 wanted, only the earliest 60 are requested")
    func capAtSixty() async {
        let center = RecordingNotificationCenter()
        let plan = Reminders.plan(at: Reminders.torontoPlace)
        #expect(plan.count == 63)
        let scheduler = NotificationScheduler(center: center)
        let outcome = await scheduler.apply(plan.reversed(), optedIn: true, now: Reminders.now,
                                            calendar: Reminders.toronto)
        #expect(Reminders.adds(await center.calls) == plan.prefix(60).map(\.identifier))
        #expect(outcome.diff.skipped.map(\.identifier) == plan.suffix(3).map(\.identifier))
        #expect(outcome.diff.skipped.allSatisfy { $0.reason == .overLimit })
        #expect(await center.peakPendingCount == 60)
    }

    @Test("Other notifications are never touched, and they shrink the room so the total stays within iOS's 64")
    func foreignNotifications() async {
        let foreign: Set<String> = ["lesson.a", "lesson.b", "lesson.c", "lesson.d", "lesson.e", "lesson.f"]
        let center = RecordingNotificationCenter(foreignIdentifiers: foreign)
        let scheduler = NotificationScheduler(center: center)
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        _ = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        #expect(Reminders.adds(await center.calls) == plan.prefix(58).map(\.identifier))
        _ = await scheduler.apply([], optedIn: false, now: Reminders.now, calendar: Reminders.toronto)
        #expect(Reminders.removes(await center.calls).joined().allSatisfy { $0.hasPrefix("prayer.") })
        #expect(await center.pendingIdentifiers == foreign)
        #expect(await center.peakPendingCount == 64)
    }

    @Test("First open of the next day: delivered reminders are gone, only the new day's are added")
    func rollForward() async {
        let center = RecordingNotificationCenter()
        let scheduler = await scheduled(Reminders.sixty(at: Reminders.torontoPlace), on: center)
        let tomorrow = Reminders.now.addingTimeInterval(86_400)
        await center.deliver(through: tomorrow)
        await center.resetCalls()
        let next = Reminders.sixty(at: Reminders.torontoPlace, after: tomorrow)
        let outcome = await scheduler.apply(next, optedIn: true, now: tomorrow, calendar: Reminders.toronto)
        let calls = await center.calls
        #expect(Reminders.removes(calls).isEmpty)
        #expect(Reminders.adds(calls).count == 5)
        #expect(outcome.diff.kept.count == 55)
        #expect(await center.pendingIdentifiers == Set(next.map(\.identifier)))
    }

    @Test("Device time zone change: every reminder is re-added for the new wall clock, none removed")
    func timeZoneChange() async throws {
        let center = RecordingNotificationCenter()
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let scheduler = await scheduled(plan, on: center)
        _ = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.vancouver)
        let calls = await center.calls
        #expect(Reminders.removes(calls).isEmpty)
        #expect(Reminders.adds(calls) == plan.map(\.identifier))
        let first = try #require(await center.scheduled.first)
        #expect(first.trigger.timeZone?.identifier == "America/Vancouver")
        #expect(Reminders.vancouver.date(from: first.trigger) == first.fireAt)
    }

    @Test("Same identifier, different text: replaced in place by one add, nothing removed")
    func changedContent() async {
        let center = RecordingNotificationCenter()
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let scheduler = await scheduled(plan, on: center)
        var changed = plan
        let old = changed[0]
        changed[0] = ReminderRequest(identifier: old.identifier, title: old.title, body: old.body + " ",
                                     fireAt: old.fireAt, playsSound: old.playsSound)
        _ = await scheduler.apply(changed, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        let calls = await center.calls
        #expect(Reminders.adds(calls) == [old.identifier])
        #expect(Reminders.removes(calls).isEmpty)
    }

    @Test("Reminders at or before now, duplicates and ids outside the prayer namespace are never requested")
    func filtered() async {
        let center = RecordingNotificationCenter()
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let past = ReminderRequest(identifier: "prayer.past", title: "t", body: "b", fireAt: Reminders.now,
                                   playsSound: true)
        let foreign = ReminderRequest(identifier: "lesson.1", title: "t", body: "b",
                                      fireAt: Reminders.now.addingTimeInterval(60), playsSound: true)
        let scheduler = NotificationScheduler(center: center)
        let outcome = await scheduler.apply([past, foreign, plan[0]] + plan, optedIn: true, now: Reminders.now,
                                            calendar: Reminders.toronto)
        let reasons = Dictionary(outcome.diff.skipped.map { ($0.reason, $0.identifier) }, uniquingKeysWith: { $1 })
        #expect(reasons[.inThePast] == "prayer.past")
        #expect(reasons[.outsideNamespace] == "lesson.1")
        #expect(reasons[.duplicate] == plan[0].identifier)
        #expect(Reminders.adds(await center.calls) == plan.map(\.identifier))
    }

    @Test("A refused request is reported and the rest still go in")
    func failedAdd() async {
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let center = RecordingNotificationCenter(failingIdentifiers: [plan[3].identifier])
        let scheduler = NotificationScheduler(center: center)
        let outcome = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        #expect(outcome.failed == [plan[3].identifier])
        #expect(outcome.scheduled.count == 59)
        #expect(await center.pendingIdentifiers.count == 59)
        // Next time round the missing one is simply added again.
        await center.stopFailing()
        await center.resetCalls()
        _ = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        #expect(Reminders.adds(await center.calls) == [plan[3].identifier])
    }

    @Test("A pending prayer reminder without our signature is replaced, not trusted")
    func unsignedPendingIsReplaced() async {
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        let center = RecordingNotificationCenter(foreignIdentifiers: [plan[0].identifier])
        let scheduler = NotificationScheduler(center: center)
        _ = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        #expect(Reminders.adds(await center.calls).first == plan[0].identifier)
    }

    @Test("Two applies at once run one after the other: the result is one whole plan, never a mix or over 60")
    func serialised() async {
        let center = RecordingNotificationCenter(yieldsBetweenCalls: true)
        let scheduler = NotificationScheduler(center: center)
        let toronto = Reminders.sixty(at: Reminders.torontoPlace)
        let vancouver = Reminders.sixty(at: Reminders.vancouverPlace)
        for _ in 0..<20 {
            async let first = scheduler.apply(toronto, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
            async let second = scheduler.apply(vancouver, optedIn: true, now: Reminders.now,
                                               calendar: Reminders.toronto)
            _ = await (first, second)
            let pending = await center.pendingIdentifiers
            #expect(pending == Set(toronto.map(\.identifier)) || pending == Set(vancouver.map(\.identifier)))
            #expect(await center.peakPendingCount <= 60)
        }
    }
}

@Suite("G1-09 calendar triggers name the same instant whether or not iOS reads their time zone")
struct ReminderTriggerTests {
    static let asr = Reminders.toronto.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 14, minute: 24))!

    func reminder(at instant: Date = asr) -> ReminderRequest {
        ReminderRequest(identifier: "prayer.2026-11-29.asr.1", title: "asr", body: "2:24 PM", fireAt: instant,
                        playsSound: true)
    }

    @Test("Device calendar and zone, era to second, with the calendar and time zone set on the components")
    func gregorian() throws {
        let trigger = ScheduledReminder(reminder(), calendar: Reminders.toronto).trigger
        #expect(trigger.calendar?.identifier == .gregorian)
        #expect(trigger.timeZone?.identifier == "America/Toronto")
        #expect([trigger.era, trigger.year, trigger.month, trigger.day] == [1, 2026, 11, 29])
        #expect([trigger.hour, trigger.minute, trigger.second] == [14, 24, 0])
        // Read with the zone set (if iOS honours it) or in the device zone (if it does not): the same instant.
        #expect(Reminders.toronto.date(from: trigger) == Self.asr)
        var floating = trigger
        floating.timeZone = nil
        #expect(Reminders.toronto.date(from: floating) == Self.asr)
    }

    @Test("A device on a Hijri, Japanese or Buddhist calendar gets components in that calendar for the same instant",
          arguments: [Calendar.Identifier.islamicUmmAlQura, .japanese, .buddhist, .gregorian])
    func otherCalendars(_ identifier: Calendar.Identifier) throws {
        let device = Reminders.calendar("America/Toronto", identifier)
        let trigger = ScheduledReminder(reminder(), calendar: device).trigger
        #expect(trigger.calendar?.identifier == identifier)
        #expect(device.date(from: trigger) == Self.asr)
    }

    @Test("Across Toronto's 2027 spring-forward, a 1:30 PM reminder keeps its wall clock and instant")
    func daylightSaving() throws {
        let after = Reminders.toronto.date(from: DateComponents(year: 2027, month: 3, day: 14, hour: 13, minute: 30))!
        let trigger = ScheduledReminder(reminder(at: after), calendar: Reminders.toronto).trigger
        #expect([trigger.month, trigger.day, trigger.hour, trigger.minute] == [3, 14, 13, 30])
        #expect(Reminders.toronto.date(from: trigger) == after)
    }

    @Test("Seconds are kept, so a reminder never fires before its prayer has begun")
    func seconds() {
        let trigger = ScheduledReminder(reminder(at: Self.asr.addingTimeInterval(42)), calendar: Reminders.toronto)
            .trigger
        #expect(trigger.second == 42)
    }

    @Test("The signature changes with anything that changes what fires, and with nothing else")
    func signature() {
        let base = ScheduledReminder(reminder(), calendar: Reminders.toronto)
        #expect(ScheduledReminder(reminder(), calendar: Reminders.toronto).signature == base.signature)
        let variants = [
            ScheduledReminder(reminder(at: Self.asr.addingTimeInterval(60)), calendar: Reminders.toronto),
            ScheduledReminder(reminder(), calendar: Reminders.vancouver),
            ScheduledReminder(reminder(), calendar: Reminders.calendar("America/Toronto", .japanese)),
            ScheduledReminder(ReminderRequest(identifier: "prayer.2026-11-29.asr.1", title: "asr ", body: "2:24 PM",
                                              fireAt: Self.asr, playsSound: true), calendar: Reminders.toronto),
            ScheduledReminder(ReminderRequest(identifier: "prayer.2026-11-29.asr.1", title: "asr", body: "2:24 PM",
                                              fireAt: Self.asr, playsSound: false), calendar: Reminders.toronto),
            // Field boundaries cannot be confused: "ab" + "c" is not "a" + "bc".
            ScheduledReminder(ReminderRequest(identifier: "prayer.2026-11-29.asr.1", title: "asr2", body: ":24 PM",
                                              fireAt: Self.asr, playsSound: true), calendar: Reminders.toronto),
        ]
        for variant in variants {
            #expect(variant.signature != base.signature)
        }
        #expect(Set(variants.map(\.signature)).count == variants.count)
    }
}
