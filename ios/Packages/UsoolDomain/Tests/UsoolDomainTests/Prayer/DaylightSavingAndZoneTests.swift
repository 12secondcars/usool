import Foundation
import Testing
@testable import UsoolDomain

/// API-shaped days from rows of "YYYY-MM-DD fajr sunrise zuhr asr asrHanafi maghrib isha" (24-hour local clocks).
func apiTimes(_ rows: [String]) -> APIPrayerTimes {
    var times = APIPrayerTimes()
    for row in rows {
        let cells = row.split(separator: " ").map(String.init)
        let date = CivilDate(iso: cells[0])!
        let standard = APIPrayerDay(
            date: date, fajr: cells[1], sunrise: cells[2], zuhr: cells[3], asr: cells[4],
            maghrib: cells[6], isha: cells[7]
        )
        var hanafi = standard
        hanafi.asr = cells[5]
        times.standard.append(standard)
        times.hanafi.append(hanafi)
    }
    return times
}

/// Turns "13:28" into "1:28 PM", the way the prototype reads it.
func reading(_ clock: String) -> String {
    let clock = ClockTime(clock)!
    let hour = clock.hour % 12 == 0 ? 12 : clock.hour % 12
    return String(format: "%d:%02d %@", hour, clock.minute, clock.hour < 12 ? "AM" : "PM")
}

@Suite("Daylight saving and time zone changes")
struct DaylightSavingAndZoneTests {
    struct Transition: Sendable, CustomTestStringConvertible {
        let name: String
        /// No recorded API fixtures yet (H-08): these are Adhan Swift's ISNA minutes, shaped like the API's.
        let rows: [String]
        var testDescription: String { name }
        var first: CivilDate { CivilDate(iso: String(rows[0].prefix(10)))! }
    }

    static let transitions = [
        Transition(name: "DST starts 2027-03-14", rows: [
            "2027-03-12 05:17 06:35 12:28 15:44 16:33 18:20 19:39",
            "2027-03-13 05:15 06:34 12:28 15:45 16:34 18:21 19:40",
            "2027-03-14 06:13 07:32 13:28 16:46 17:35 19:22 20:41",
            "2027-03-15 06:11 07:30 13:27 16:47 17:35 19:24 20:43",
            "2027-03-16 06:09 07:28 13:27 16:47 17:36 19:25 20:44",
        ]),
        Transition(name: "DST ends 2027-11-07", rows: [
            "2027-11-05 06:37 07:58 13:02 15:39 16:20 18:03 19:24",
            "2027-11-06 06:38 08:00 13:02 15:38 16:19 18:02 19:23",
            "2027-11-07 05:40 07:01 12:02 14:37 15:18 17:01 18:22",
            "2027-11-08 05:41 07:02 12:02 14:36 15:16 17:00 18:21",
            "2027-11-09 05:42 07:04 12:02 14:35 15:15 16:59 18:20",
        ]),
    ]

    func schedule(_ transition: Transition) -> PrayerSchedule {
        PrayerSchedule.build(
            api: apiTimes(transition.rows),
            device: StubCalculator(),
            dates: CivilDate.window(from: transition.first, days: 5),
            context: Toronto.context
        )
    }

    /// Every prayer the schedule offers, found by asking "what's next?" from the first midnight onwards.
    func walk(_ schedule: PrayerSchedule, from start: Date, school: SchoolOfLaw) -> [ScheduledPrayer] {
        var seen: [ScheduledPrayer] = []
        var now = start
        while let next = schedule.next(after: now, school: school), seen.count < 100 {
            seen.append(next)
            now = next.time
        }
        return seen
    }

    @Test("PR-5 Toronto across both 2027 DST changes: no duplicate or missing prayer", arguments: transitions)
    func noDuplicateOrMissingPrayer(_ transition: Transition) {
        let schedule = schedule(transition)
        #expect(schedule.days.allSatisfy { $0.source == .api })
        for school in [SchoolOfLaw.maliki, .hanafi] {
            let seen = walk(schedule, from: Toronto.calendar.instant(transition.first, 0, 0), school: school)
            #expect(seen.count == 25)
            #expect(seen.map(\.name) == Array(repeating: PrayerName.allCases, count: 5).flatMap { $0 })
            #expect(seen.map(\.date) == schedule.days.flatMap { Array(repeating: $0.date, count: 5) })
            #expect(Set(seen.map(\.time)).count == 25)
            #expect(seen.allSatisfy { CivilDate.containing($0.time, in: Toronto.calendar) == $0.date })
        }
    }

    @Test("PR-5 every time reads as the API's local clock on its own side of the change", arguments: transitions)
    func readingsMatchTheClocks(_ transition: Transition) throws {
        let schedule = schedule(transition)
        for row in transition.rows {
            let cells = row.split(separator: " ").map(String.init)
            let day = try #require(schedule.day(for: CivilDate(iso: cells[0])!))
            let times = [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi, day.maghrib, day.isha]
            #expect(times.map { clockText($0) } == cells.dropFirst().map(reading))
        }
    }

    @Test("PR-5 local clocks jump an hour while each prayer's instant moves by about a day", arguments: transitions)
    func instantsStayContinuous(_ transition: Transition) {
        let days = schedule(transition).days
        let paths: [KeyPath<PrayerDay, Date>] = [\.fajr, \.sunrise, \.zuhr, \.asr, \.asrHanafi, \.maghrib, \.isha]
        for (before, after) in zip(days, days.dropFirst()) {
            for path in paths {
                let gap = after[keyPath: path].timeIntervalSince(before[keyPath: path])
                #expect(abs(gap - 86_400) <= 3 * 60, "\(after.date) \(path): \(gap / 3_600) h")
            }
        }
    }

    @Test("PR-5 device-calculated days cross both changes without a duplicate or missing prayer",
          arguments: transitions)
    func deviceDaysAcrossTheChange(_ transition: Transition) {
        let schedule = PrayerSchedule.build(
            api: APIPrayerTimes(),
            device: SolarStub(),
            dates: CivilDate.window(from: transition.first, days: 5),
            context: Toronto.context
        )
        let seen = walk(schedule, from: Toronto.calendar.instant(transition.first, 0, 0), school: .maliki)
        #expect(seen.count == 25)
        #expect(Set(seen.map(\.time)).count == 25)
        #expect(seen.allSatisfy { $0.source == .device })
        #expect(seen.allSatisfy { CivilDate.containing($0.time, in: Toronto.calendar) == $0.date })
    }

    @Test("A local time the clocks skip moves later by the gap; a repeated one is its first occurrence")
    func skippedAndRepeatedLocalTimes() throws {
        let spring = CivilDate(year: 2027, month: 3, day: 14)
        let fall = CivilDate(year: 2027, month: 11, day: 7)
        let skipped = try #require(spring.instant(at: ClockTime(hour: 2, minute: 30)!, in: Toronto.calendar))
        let repeated = try #require(fall.instant(at: ClockTime(hour: 1, minute: 30)!, in: Toronto.calendar))
        #expect(skipped == Toronto.calendar.instant(spring, 3, 30))
        #expect(Toronto.calendar.timeZone.secondsFromGMT(for: repeated) == -4 * 3_600)
    }

    // MARK: PR-7

    static let vancouverCalendar = Calendar.gregorian("America/Vancouver")
    static let vancouver = PrayerContext(
        place: PrayerPlace(latitude: 49.2827, longitude: -123.1207), method: .isna, calendar: vancouverCalendar
    )
    /// Adhan Swift's ISNA minutes for Vancouver in the zone's current rules (tzdata 2026c: UTC-7 all year).
    static let vancouverAPI = apiTimes([
        "2026-11-29 07:08 08:44 13:02 14:57 15:31 17:18 18:53",
        "2026-11-30 07:09 08:45 13:02 14:57 15:31 17:17 18:53",
    ])

    @Test("PR-7 Toronto to Vancouver: times recomputed for the new place and zone; the reminder plan is rebuilt")
    func torontoToVancouver() throws {
        let vancouver = Self.vancouver
        #expect(vancouver.requiresRebuild(from: Toronto.context))

        let toronto = Toronto.twoDaySchedule()
        let moved = PrayerSchedule.build(
            api: Self.vancouverAPI,
            device: StubCalculator(calendar: Self.vancouverCalendar),
            dates: CivilDate.window(from: Toronto.snapshotDay, days: 2),
            context: vancouver
        )
        let day = try #require(moved.day(for: Toronto.snapshotDay))
        #expect(clockText(day.maghrib, in: Self.vancouverCalendar) == "5:18 PM")
        #expect(day.maghrib == Self.vancouverCalendar.instant(Toronto.snapshotDay, 17, 18))

        // 18:30 in Toronto is after ʿIshaʾ there, but still before Maghrib in Vancouver.
        let instant = Toronto.at(18, 30)
        #expect(toronto.next(after: instant, school: .maliki)?.name == .fajr)
        let next = try #require(moved.next(after: instant, school: .maliki))
        #expect(next.name == .maghrib)
        #expect(next.date == Toronto.snapshotDay)

        // Ticks follow the new zone's midnight: 00:30 in Toronto is still the 29th in Vancouver.
        let afterTorontoMidnight = Toronto.at(0, 30, on: Toronto.nextDay)
        #expect(CivilDate.containing(afterTorontoMidnight, in: toronto.calendar) == Toronto.nextDay)
        #expect(CivilDate.containing(afterTorontoMidnight, in: moved.calendar) == Toronto.snapshotDay)
    }

    struct RebuildCase: Sendable, CustomTestStringConvertible {
        let why: String
        let previous: PrayerContext?
        let rebuild: Bool
        var testDescription: String { why }
    }

    static let rebuildCases: [RebuildCase] = {
        let base = Toronto.context
        var otherLocale = Toronto.calendar
        otherLocale.locale = Locale(identifier: "fr_CA")
        otherLocale.firstWeekday = 2
        func context(_ lat: Double, _ lon: Double, _ method: PrayerCalculationMethod = .isna,
                     _ calendar: Calendar = Toronto.calendar) -> PrayerContext {
            PrayerContext(place: PrayerPlace(latitude: lat, longitude: lon), method: method, calendar: calendar)
        }
        return [
            RebuildCase(why: "nothing stored yet", previous: nil, rebuild: true),
            RebuildCase(why: "unchanged", previous: base, rebuild: false),
            RebuildCase(why: "GPS jitter inside one 2 dp area", previous: context(43.6539, -79.3801), rebuild: false),
            RebuildCase(why: "a different 2 dp area", previous: context(43.6632, -79.3832), rebuild: true),
            RebuildCase(why: "another method", previous: context(43.6532, -79.3832, .muslimWorldLeague), rebuild: true),
            RebuildCase(why: "same offsets, different zone",
                        previous: context(43.6532, -79.3832, .isna, .gregorian("America/New_York")), rebuild: true),
            RebuildCase(why: "only the calendar's locale and first weekday",
                        previous: context(43.6532, -79.3832, .isna, otherLocale), rebuild: false),
        ]
    }()

    @Test("Times and reminders are rebuilt only when the area, method or zone changes", arguments: rebuildCases)
    func rebuildOnlyWhenNeeded(_ testCase: RebuildCase) {
        #expect(Toronto.context.requiresRebuild(from: testCase.previous) == testCase.rebuild)
    }

    struct AreaCase: Sendable {
        let latitude: Double
        let longitude: Double
        let key: String
    }

    @Test("The area key is the place rounded to 2 dp, the only form that leaves the phone", arguments: [
        AreaCase(latitude: 43.6532, longitude: -79.3832, key: "43.65,-79.38"),
        AreaCase(latitude: 49.2827, longitude: -123.1207, key: "49.28,-123.12"),
        AreaCase(latitude: -33.8688, longitude: 151.2093, key: "-33.87,151.21"),
        AreaCase(latitude: 21.4225, longitude: 39.8262, key: "21.42,39.83"),
        AreaCase(latitude: 0.001, longitude: -0.004, key: "0.00,0.00"),
        AreaCase(latitude: 90, longitude: -180, key: "90.00,-180.00"),
    ])
    func areaKey(_ testCase: AreaCase) {
        let place = PrayerPlace(latitude: testCase.latitude, longitude: testCase.longitude)
        #expect(place.areaKey == testCase.key)
        #expect(String(format: "%.2f,%.2f", place.rounded.latitude, place.rounded.longitude) == testCase.key)
        #expect(abs(place.rounded.latitude * 100 - (place.rounded.latitude * 100).rounded()) < 1e-6)
    }
}

/// Device times that behave like the sun: the same UTC instants every day (Fajr 10:15Z ... ʿIshaʾ 00:40Z next day),
/// so local clocks shift with daylight saving while the instants do not.
struct SolarStub: DeviceCalculator {
    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        let utc = Calendar.gregorian("UTC")
        func at(_ hour: Int, _ minute: Int) -> Date { utc.instant(date, hour, minute) }
        return DeviceDayTimes(
            fajr: at(10, 15), sunrise: at(11, 34), zuhr: at(17, 28), asr: at(20, 45), asrHanafi: at(21, 34),
            maghrib: at(23, 21), isha: at(24, 40)
        )
    }
}
