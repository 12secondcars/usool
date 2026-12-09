import Foundation
import Testing
@testable import UsoolDomain

/// Reykjavik (64.1466, -21.9426) in late June 2027, as the vendored Adhan Swift 1.5.0 gives it with ISNA: Fajr 02:31,
/// sunrise 02:55, Zuhr 13:31, ʿAsr 18:23, Hanafi ʿAsr 19:46, then Maghrib 00:04 and ʿIshaʾ 00:28 after midnight.
struct ReykjavikJuneStub: DeviceCalculator {
    static let calendar = Calendar.gregorian("Atlantic/Reykjavik")

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ day: CivilDate, _ hour: Int, _ minute: Int) -> Date { Self.calendar.instant(day, hour, minute) }
        let next = date.adding(days: 1)
        return DeviceDayTimes(
            fajr: local(date, 2, 31), sunrise: local(date, 2, 55), zuhr: local(date, 13, 31), asr: local(date, 18, 23),
            asrHanafi: local(date, 19, 46), maghrib: local(next, 0, 4), isha: local(next, 0, 28)
        )
    }
}

/// Akureyri (65.68°N) around 10 June 2027 with Umm al-Qura, as Adhan gives it: Fajr 01:48, sunrise 02:01, Zuhr
/// 13:12, ʿAsr 18:08, Hanafi ʿAsr 19:32, Maghrib 00:22 and ʿIshaʾ 01:52 after midnight, so each night's ʿIshaʾ comes
/// after the next morning's Fajr (the short-night gap recorded for H-04).
struct ShortNightStub: DeviceCalculator {
    static let calendar = Calendar.gregorian("Atlantic/Reykjavik")

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        func local(_ day: CivilDate, _ hour: Int, _ minute: Int) -> Date { Self.calendar.instant(day, hour, minute) }
        let next = date.adding(days: 1)
        return DeviceDayTimes(
            fajr: local(date, 1, 48), sunrise: local(date, 2, 1), zuhr: local(date, 13, 12), asr: local(date, 18, 8),
            asrHanafi: local(date, 19, 32), maghrib: local(next, 0, 22), isha: local(next, 1, 52)
        )
    }
}

/// Another calculator with some dates taken away (the sun does not rise or set there those days).
struct WithoutDates<Base: DeviceCalculator>: DeviceCalculator {
    let base: Base
    let missing: Set<CivilDate>

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        missing.contains(date) ? nil : base.times(on: date, at: place, in: timeZone, method: method)
    }
}

@Suite("Prayers after local midnight")
struct AfterMidnightTests {
    static let anchorage = PrayerContext(
        place: PrayerPlace(latitude: 61.2181, longitude: -149.9003), method: .isna, calendar: AnchorageJuneStub.calendar
    )
    static let reykjavik = PrayerContext(
        place: PrayerPlace(latitude: 64.1466, longitude: -21.9426), method: .isna, calendar: ReykjavikJuneStub.calendar
    )
    static let akureyri = PrayerContext(
        place: PrayerPlace(latitude: 65.6835, longitude: -18.0878), method: .ummAlQura,
        calendar: ShortNightStub.calendar
    )
    let june21 = CivilDate(year: 2027, month: 6, day: 21)
    let june22 = CivilDate(year: 2027, month: 6, day: 22)

    func reykjavikSchedule() -> PrayerSchedule {
        PrayerSchedule.build(
            api: APIPrayerTimes(), device: ReykjavikJuneStub(), dates: CivilDate.window(from: june22, days: 12),
            context: Self.reykjavik
        )
    }

    @Test("PR-4 after midnight, yesterday's Maghrib and then its ʿIshaʾ are next until each begins (Reykjavik, June)")
    func yesterdaysMaghribThenIsha() throws {
        let schedule = reykjavikSchedule()
        let calendar = ReykjavikJuneStub.calendar
        let first = try #require(schedule.next(after: calendar.instant(june22, 0, 1), school: .shafii))
        #expect(first.name == .maghrib)
        #expect(first.date == june21)
        #expect(first.time == calendar.instant(june22, 0, 4))
        let second = try #require(schedule.next(after: first.time, school: .shafii))
        #expect(second.name == .isha)
        #expect(second.date == june21)
        #expect(second.time == calendar.instant(june22, 0, 28))
        let third = try #require(schedule.next(after: second.time, school: .shafii))
        #expect(third.name == .fajr)
        #expect(third.date == june22)
        #expect(clockText(third.time, in: calendar) == "2:31 AM")
    }

    @Test("PR-4 the reminder plan after midnight starts with yesterday's Maghrib and ʿIshaʾ (Reykjavik, June)")
    func planKeepsYesterdaysEvening() throws {
        let calendar = ReykjavikJuneStub.calendar
        let plan = NotificationPlan.make(
            times: reykjavikSchedule(), prefs: NotificationPrefs(school: .hanbali), now: calendar.instant(june22, 0, 1)
        )
        #expect(plan.prefix(3).map(\.prayer) == [.maghrib, .isha, .fajr])
        #expect(plan.prefix(3).map(\.date) == [june21, june21, june22])
        let maghrib = try #require(plan.first)
        #expect(maghrib.fireAt == calendar.instant(june22, 0, 4))
        #expect([maghrib.fireComponents.day, maghrib.fireComponents.hour, maghrib.fireComponents.minute] == [22, 0, 4])
        #expect(maghrib.id == "prayer.2027-06-21.maghrib.\(Int(maghrib.fireAt.timeIntervalSince1970))")
    }

    @Test("PR-4 at 00:10 the plan keeps the 00:22 ʿIshaʾ and still holds 60 reminders, in order (Anchorage, June)")
    func anchoragePlanAfterMidnight() throws {
        let calendar = AnchorageJuneStub.calendar
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: AnchorageJuneStub(), dates: CivilDate.window(from: june22, days: 12),
            context: Self.anchorage
        )
        let now = calendar.instant(june22, 0, 10)
        let plan = NotificationPlan.make(times: schedule, prefs: NotificationPrefs(school: .maliki), now: now)
        #expect(plan.count == 60)
        #expect(Set(plan.map(\.id)).count == 60)
        #expect(zip(plan, plan.dropFirst()).allSatisfy { $0.fireAt < $1.fireAt })
        #expect(plan.first?.prayer == .isha)
        #expect(plan.first?.date == june21)
        #expect(plan.first?.fireAt == calendar.instant(june22, 0, 22))
        #expect(plan.allSatisfy { $0.fireAt > now })
    }

    @Test("Once yesterday's ʿIshaʾ has begun, today's Fajr is next (Anchorage, 00:22)")
    func afterYesterdaysIshaComesFajr() throws {
        let calendar = AnchorageJuneStub.calendar
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: AnchorageJuneStub(), dates: CivilDate.window(from: june22, days: 2),
            context: Self.anchorage
        )
        let next = try #require(schedule.next(after: calendar.instant(june22, 0, 22), school: .hanafi))
        #expect(next.name == .fajr)
        #expect(next.date == june22)
        #expect(next.time == calendar.instant(june22, 3, 41))
    }

    @Test("PR-4 through the API: the day before comes from the payload when it has it, otherwise from the device")
    func dayBeforeFromAPIOrDevice() throws {
        let calendar = AnchorageJuneStub.calendar
        let rows = [
            "2027-06-21 03:42 04:21 14:02 18:46 20:07 23:42 00:21",
            "2027-06-22 03:42 04:21 14:02 18:46 20:07 23:43 00:21",
            "2027-06-23 03:43 04:21 14:03 18:46 20:07 23:43 00:22",
        ]
        let withEve = PrayerSchedule.build(
            api: apiTimes(rows), device: AnchorageJuneStub(), dates: CivilDate.window(from: june22, days: 2),
            context: Self.anchorage
        )
        let fromAPI = try #require(withEve.next(after: calendar.instant(june22, 0, 10), school: .maliki))
        #expect(fromAPI.name == .isha)
        #expect(fromAPI.date == june21)
        #expect(fromAPI.source == .api)
        #expect(fromAPI.time == calendar.instant(june22, 0, 21))

        let withoutEve = PrayerSchedule.build(
            api: apiTimes(Array(rows.dropFirst())), device: AnchorageJuneStub(),
            dates: CivilDate.window(from: june22, days: 2), context: Self.anchorage
        )
        let fromDevice = try #require(withoutEve.next(after: calendar.instant(june22, 0, 10), school: .maliki))
        #expect(fromDevice.name == .isha)
        #expect(fromDevice.date == june21)
        #expect(fromDevice.source == .device)
        #expect(fromDevice.time == calendar.instant(june22, 0, 22))
        #expect(withoutEve.days.map(\.source) == [.device, .api, .api])
    }

    @Test("The day before each run of dates is kept only for a prayer after its midnight, and never unavailable")
    func whichDaysBeforeAreKept() {
        let june24 = june22.adding(days: 2)
        let gaps = PrayerSchedule.build(
            api: APIPrayerTimes(), device: AnchorageJuneStub(), dates: [june24, june22], context: Self.anchorage
        )
        #expect(gaps.days.map(\.date) == [june21, june22, june22.adding(days: 1), june24])
        #expect(gaps.unavailable.isEmpty)

        let noEve = PrayerSchedule.build(
            api: APIPrayerTimes(), device: WithoutDates(base: AnchorageJuneStub(), missing: [june21]),
            dates: [june22], context: Self.anchorage
        )
        #expect(noEve.days.map(\.date) == [june22])
        #expect(noEve.unavailable.isEmpty)

        // Toronto's ʿIshaʾ is before midnight, so the day before is not kept.
        let toronto = PrayerSchedule.build(
            api: Toronto.api, device: StubCalculator(), dates: [Toronto.nextDay], context: Toronto.context
        )
        #expect(toronto.days.map(\.date) == [Toronto.nextDay])
    }

    @Test("Where a night's ʿIshaʾ comes after the next Fajr, next is the earliest start (Umm al-Qura, 65.7°N, June)")
    func overlappingNightGoesByStartTime() throws {
        let calendar = ShortNightStub.calendar
        let june10 = CivilDate(year: 2027, month: 6, day: 10)
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(), device: ShortNightStub(), dates: CivilDate.window(from: june10, days: 3),
            context: Self.akureyri
        )
        var seen: [String] = []
        var now = calendar.instant(june10, 1, 30)
        for _ in 0..<4 {
            let next = try #require(schedule.next(after: now, school: .maliki))
            seen.append("\(next.name.rawValue) \(next.date) \(clockText(next.time, in: calendar))")
            now = next.time
        }
        #expect(seen == [
            "fajr 2027-06-10 1:48 AM", "isha 2027-06-09 1:52 AM", "zuhr 2027-06-10 1:12 PM", "asr 2027-06-10 6:08 PM",
        ])
    }
}
