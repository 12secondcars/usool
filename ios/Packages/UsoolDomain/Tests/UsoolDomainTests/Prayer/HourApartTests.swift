import Foundation
import Testing
@testable import UsoolDomain

/// One of a day's seven times, so a test can move each on its own.
enum DayTime: String, CaseIterable, Sendable {
    case fajr, sunrise, zuhr, asr, asrHanafi, maghrib, isha

    func of(_ day: PrayerDay) -> Date {
        switch self {
        case .fajr: day.fajr
        case .sunrise: day.sunrise
        case .zuhr: day.zuhr
        case .asr: day.asr
        case .asrHanafi: day.asrHanafi
        case .maghrib: day.maghrib
        case .isha: day.isha
        }
    }

    static func all(of day: PrayerDay) -> [Date] {
        allCases.map { $0.of(day) }
    }
}

/// A device whose times are other API-shaped days read on `calendar`'s clock, each moved a set number of minutes
/// (device minus those days): `moves[time]`, or `shift` for every time not listed. Nil on `missing` dates and on
/// dates the base does not have.
struct OffsetStub: DeviceCalculator {
    let base: APIPrayerTimes
    var calendar: Calendar = Toronto.calendar
    var shift = 60
    var moves: [DayTime: Int] = [:]
    var highLatitude: HighLatitudeNote?
    var missing: Set<CivilDate> = []

    func times(
        on date: CivilDate, at place: PrayerPlace, in timeZone: TimeZone, method: PrayerCalculationMethod
    ) -> DeviceDayTimes? {
        guard !missing.contains(date),
              let standard = base.standard.first(where: { $0.date == date }),
              let hanafi = base.hanafi.first(where: { $0.date == date }),
              let day = PrayerDay(standard: standard, hanafi: hanafi, calendar: calendar) else { return nil }
        func moved(_ time: DayTime) -> Date {
            time.of(day).addingTimeInterval(TimeInterval((moves[time] ?? shift) * 60))
        }
        return DeviceDayTimes(
            fajr: moved(.fajr), sunrise: moved(.sunrise), zuhr: moved(.zuhr), asr: moved(.asr),
            asrHanafi: moved(.asrHanafi), maghrib: moved(.maghrib), isha: moved(.isha), highLatitude: highLatitude
        )
    }
}

/// H-36, decided by Josh on 7 Dec 2026 ("Use the device when they're an hour apart"): on some days islamicapi.com
/// writes a whole day's clocks in an offset an hour from the phone's. When sunrise, Zuhr and Maghrib are each 55 to
/// 65 minutes from the device's, all the same way, the day is the device's, keeping the API's Hijri date.
@Suite("The API's clocks an hour off the phone's (H-36)")
struct HourApartTests {
    let date = Toronto.snapshotDay

    func build(_ device: OffsetStub, api: APIPrayerTimes = Toronto.api) -> PrayerSchedule {
        PrayerSchedule.build(api: api, device: device, dates: [date], context: Toronto.context)
    }

    /// Toronto 29 Nov as the API gives it, which is what `build` shows when the rule does not apply.
    func apiDay() throws -> PrayerDay {
        try #require(PrayerDay(standard: Toronto.standard, hanafi: Toronto.hanafi, calendar: Toronto.calendar))
    }

    /// The device's own day for the date, as `build` shows it with no API payload. Requiring it proves the device
    /// day would be accepted, so a test that expects the API's day can only pass or fail on the rule.
    func deviceDay(_ device: OffsetStub) throws -> PrayerDay {
        let alone = PrayerSchedule.build(api: APIPrayerTimes(), device: device, dates: [date], context: Toronto.context)
        return try #require(alone.day(for: date))
    }

    // MARK: The rule applies

    struct HourCase: Sendable, CustomTestStringConvertible {
        let shift: Int
        let fajr: String
        let maghrib: String
        let sunriseWindow: String
        var testDescription: String { shift > 0 ? "API an hour earlier" : "API an hour later" }
    }

    @Test("An hour apart on sunrise, Zuhr and Maghrib, the same way: all seven times are the device's", arguments: [
        HourCase(shift: 60, fajr: "7:04 AM", maghrib: "5:43 PM", sunriseWindow: "8:29 to 8:44"),
        HourCase(shift: -60, fajr: "5:04 AM", maghrib: "3:43 PM", sunriseWindow: "6:29 to 6:44"),
    ])
    func anHourApartIsTheDevicesDay(_ testCase: HourCase) throws {
        let note = HighLatitudeNote(rule: .seventhOfTheNight, prayers: [.fajr, .isha])
        let device = OffsetStub(base: Toronto.api, shift: testCase.shift, highLatitude: note)
        let day = try #require(build(device).day(for: date))
        let expected = try deviceDay(device)

        #expect(day.source == .device)
        #expect(DayTime.all(of: day) == DayTime.all(of: expected))
        #expect(clockText(day.fajr) == testCase.fajr)
        #expect(clockText(day.maghrib) == testCase.maghrib)
        #expect(day.highLatitude == note)
        #expect(day.prayers(for: .hanafi).allSatisfy { $0.source == .device })
        #expect(day.prayers(for: .maliki).allSatisfy { $0.source == .device })
    }

    @Test("Fajr, ʿAsr and ʿIshaʾ are no signal: the rule reads sunrise, Zuhr and Maghrib only", arguments: [60, -60])
    func methodTimesDoNotBlockTheRule(_ shift: Int) throws {
        // As at high latitude, where the method and high-latitude rule move Fajr, ʿAsr and ʿIshaʾ apart (H-36).
        let device = OffsetStub(
            base: Toronto.api, shift: shift, moves: [.fajr: shift + 25, .asr: shift + 11, .isha: 0]
        )
        let expected = try deviceDay(device)
        let day = try #require(build(device).day(for: date))
        #expect(day.source == .device)
        #expect(DayTime.all(of: day) == DayTime.all(of: expected))
    }

    @Test("A day taken from the device for being an hour apart keeps the API's Hijri date for the civil date",
          arguments: [60, -60])
    func keepsTheAPIsHijriDate(_ shift: Int) throws {
        let api = try apiDay()
        let day = try #require(build(OffsetStub(base: Toronto.api, shift: shift)).day(for: date))
        #expect(day.source == .device)
        #expect(day.hijri == HijriDate(day: 19, month: 6, year: 1448, monthName: "(API month name)", source: .api))
        #expect(day.hijri == api.hijri)
    }

    @Test("Its avoid windows follow the device's times; the API's carry the same hour error", arguments: [
        HourCase(shift: 60, fajr: "7:04 AM", maghrib: "5:43 PM", sunriseWindow: "8:29 to 8:44"),
        HourCase(shift: -60, fajr: "5:04 AM", maghrib: "3:43 PM", sunriseWindow: "6:29 to 6:44"),
    ])
    func avoidWindowsFollowTheDevice(_ testCase: HourCase) throws {
        let api = try apiDay()
        let day = try #require(build(OffsetStub(base: Toronto.api, shift: testCase.shift)).day(for: date))
        #expect(day.avoid.source == .device)
        #expect(day.avoid == AvoidWindows.derived(sunrise: day.sunrise, zuhr: day.zuhr, maghrib: day.maghrib))
        #expect(spanText(day.avoid.sunrise) == testCase.sunriseWindow)
        #expect(day.avoid != api.avoid)
    }

    // MARK: The rule does not apply: the API's day, unchanged

    struct MoveCase: Sendable, CustomTestStringConvertible {
        let why: String
        let shift: Int
        let moves: [DayTime: Int]
        var testDescription: String { why }
    }

    @Test("Within 2 minutes on sunrise, Zuhr and Maghrib: the API's day, unchanged", arguments: [
        MoveCase(why: "every time equal", shift: 0, moves: [:]),
        MoveCase(why: "2, 2 and 1 minutes, mixed ways", shift: 0, moves: [.sunrise: 2, .zuhr: -2, .maghrib: 1]),
        MoveCase(why: "2 minutes later on all seven", shift: 2, moves: [:]),
        MoveCase(why: "2 minutes earlier on all seven", shift: -2, moves: [:]),
    ])
    func withinTwoMinutesIsTheAPIsDay(_ testCase: MoveCase) throws {
        let device = OffsetStub(base: Toronto.api, shift: testCase.shift, moves: testCase.moves)
        _ = try deviceDay(device)
        let api = try apiDay()
        #expect(try #require(build(device).day(for: date)) == api)
    }

    /// The limit of Josh's "an hour apart" (H-36): other whole shifts are left as the API wrote them, as before.
    @Test("Half an hour or two hours apart is not this rule: the API's day", arguments: [30, -30, 120, -120])
    func otherShiftsKeepTheAPIsDay(_ shift: Int) throws {
        let device = OffsetStub(base: Toronto.api, shift: shift)
        _ = try deviceDay(device)
        let api = try apiDay()
        #expect(try #require(build(device).day(for: date)) == api)
    }

    @Test("Fajr, ʿIshaʾ or ʿAsr an hour apart while sunrise, Zuhr and Maghrib agree: the API's day", arguments: [
        MoveCase(why: "Fajr earlier, ʿIshaʾ later", shift: 0, moves: [.fajr: -60, .isha: 60]),
        MoveCase(why: "Fajr later, ʿIshaʾ earlier", shift: 0, moves: [.fajr: 60, .isha: -60]),
        MoveCase(why: "Fajr, both ʿAsr times and ʿIshaʾ later", shift: 0,
                 moves: [.fajr: 60, .asr: 60, .asrHanafi: 60, .isha: 60]),
    ])
    func onlyMethodTimesApartIsTheAPIsDay(_ testCase: MoveCase) throws {
        let device = OffsetStub(base: Toronto.api, shift: testCase.shift, moves: testCase.moves)
        _ = try deviceDay(device)
        let api = try apiDay()
        #expect(try #require(build(device).day(for: date)) == api)
    }

    struct BoundaryCase: Sendable, CustomTestStringConvertible {
        let time: DayTime
        let minutes: Int
        let applies: Bool
        var testDescription: String { "\(time.rawValue) \(minutes > 0 ? "+" : "")\(minutes), others \(sign * 60)" }
        var sign: Int { minutes > 0 ? 1 : -1 }
    }

    static let boundaries: [BoundaryCase] = [DayTime.sunrise, .zuhr, .maghrib].flatMap { time in
        [(54, false), (55, true), (65, true), (66, false)].flatMap { minutes, applies in
            [
                BoundaryCase(time: time, minutes: minutes, applies: applies),
                BoundaryCase(time: time, minutes: -minutes, applies: applies),
            ]
        }
    }

    @Test("Each of sunrise, Zuhr and Maghrib must be 55 to 65 minutes apart: 54 no, 55 yes, 65 yes, 66 no",
          arguments: boundaries)
    func boundary(_ testCase: BoundaryCase) throws {
        let device = OffsetStub(base: Toronto.api, shift: testCase.sign * 60, moves: [testCase.time: testCase.minutes])
        let api = try apiDay()
        let fromDevice = try #require(try deviceDay(device).with(hijri: api.hijri))
        let day = try #require(build(device).day(for: date))
        #expect(day == (testCase.applies ? fromDevice : api))
        #expect(day.source == (testCase.applies ? .device : .api))
    }

    static let mixed: [MoveCase] = [DayTime.sunrise, .zuhr, .maghrib].flatMap { odd in
        [60, -60].map { oddShift in
            var moves: [DayTime: Int] = [.sunrise: -oddShift, .zuhr: -oddShift, .maghrib: -oddShift]
            moves[odd] = oddShift
            return MoveCase(why: "\(odd.rawValue) \(oddShift), the other two \(-oddShift)", shift: 0, moves: moves)
        }
    }

    @Test("An hour apart on sunrise, Zuhr and Maghrib but not all the same way: the API's day", arguments: mixed)
    func mixedDirectionsIsTheAPIsDay(_ testCase: MoveCase) throws {
        let device = OffsetStub(base: Toronto.api, shift: testCase.shift, moves: testCase.moves)
        _ = try deviceDay(device)
        let api = try apiDay()
        #expect(try #require(build(device).day(for: date)) == api)
    }

    @Test("An hour apart but the device has no day for the date: the API's day")
    func noDeviceDayIsTheAPIsDay() throws {
        let device = OffsetStub(base: Toronto.api, shift: 60, missing: [date])
        let api = try apiDay()
        let schedule = build(device)
        #expect(try #require(schedule.day(for: date)) == api)
        #expect(schedule.unavailable.isEmpty)
    }

    @Test("An hour apart but the device's day is refused (times out of order): the API's day")
    func refusedDeviceDayIsTheAPIsDay() throws {
        let device = OffsetStub(base: Toronto.api, shift: 60, moves: [.fajr: 150])
        let alone = PrayerSchedule.build(api: APIPrayerTimes(), device: device, dates: [date], context: Toronto.context)
        #expect(alone.unavailable == [date])
        let api = try apiDay()
        #expect(try #require(build(device).day(for: date)) == api)
    }

    @Test("Without an API day the device's day is unchanged: the phone's Hijri date, no API in sight")
    func noAPIDayIsUnchanged() throws {
        let day = try deviceDay(OffsetStub(base: Toronto.api, shift: 60))
        #expect(day.hijri == HijriDate.offline(for: date))
        #expect(day.avoid.source == .device)
    }
}

extension PrayerDay {
    /// The same day with another Hijri date, for comparing a whole day in a test.
    func with(hijri: HijriDate) -> PrayerDay? {
        PrayerDay(
            date: date, fajr: fajr, sunrise: sunrise, zuhr: zuhr, asr: asr, asrHanafi: asrHanafi, maghrib: maghrib,
            isha: isha, source: source, highLatitude: highLatitude, hijri: hijri, avoid: avoid
        )
    }
}
