import Foundation
import Testing
@testable import UsoolPlatform

/// The doubt review of the ʿAsr change (8 Dec 2026): near the days polar day begins and ends, where the sun only just
/// sets, Adhan's one-step solution for the sun 50′ below the horizon can land far from where the sun is, so its
/// Maghrib can come hours before the sun has set and its sunrise long after the sun is up. ʿIshaʾ and Fajr are worked
/// out from those times and the night between them, so they are wrong too. The device checks Adhan's sunrise, its
/// Maghrib and the next sunrise (where the night ends) against the sun and refuses a day where one misses: the domain
/// then shows the API's day for that date or lists it as unavailable. Every expected instant here is the tests' own
/// sun's (`SolarOracle`, NOAA's equations), never typed.
@Suite("Adhan's sunrise and Maghrib checked against the sun (doubt review, 8 Dec 2026)")
struct AdhanHorizonTests {
    typealias Calculator = AdhanPrayerCalculator

    /// Where the sun's centre is at sunrise and sunset by Adhan's convention: 50′ below the horizon.
    static let horizonAngle = 50.0 / 60

    struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let latitude: Double
        let longitude: Double
        let zone: String
        let date: DateComponents
        var testDescription: String { name }

        func request(_ method: Calculator.Method = .isna) throws -> Calculator.Request {
            let timeZone = try #require(TimeZone(identifier: zone))
            return try #require(Calculator.Request(
                date: date, latitude: latitude, longitude: longitude, timeZone: timeZone, method: method
            ))
        }

        func altitude(_ instant: Date) -> Double {
            SolarOracle.altitude(at: instant, latitude: latitude, longitude: longitude)
        }

        /// The sun's own sunset after `instant`, by the tests' sun.
        func sunset(after instant: Date) -> Date? {
            SolarOracle.crossing(
                from: instant, angle: AdhanHorizonTests.horizonAngle, latitude: latitude, longitude: longitude,
                forward: true
            )
        }
    }

    /// The reviewer's three (67.9°N and 66.1°N on Edmonton's meridian, and 65.9°N west of the date line), and a day
    /// the sun only just sets, where Adhan's Maghrib is early with the sun only a few hundredths of a degree up.
    static let earlyMaghrib = [
        Case(name: "67.9°N 113.5°W, 17 Jul 2027", latitude: 67.9, longitude: -113.4938, zone: "America/Edmonton",
             date: DateComponents(year: 2027, month: 7, day: 17)),
        Case(name: "66.1°N 113.5°W, 2 Jul 2027", latitude: 66.1, longitude: -113.4938, zone: "America/Edmonton",
             date: DateComponents(year: 2027, month: 7, day: 2)),
        Case(name: "65.9°N 178.8°W (Fiji time), 29 Jun 2045", latitude: 65.9, longitude: -178.8, zone: "Pacific/Fiji",
             date: DateComponents(year: 2045, month: 6, day: 29)),
        Case(name: "69.4°N 68.5°W, 18 May 2026 (the sun only just sets)", latitude: 69.4, longitude: -68.5170,
             zone: "America/Iqaluit", date: DateComponents(year: 2026, month: 5, day: 18)),
    ]

    @Test("Adhan's Maghrib minutes to hours before the sun sets: the day is refused, for every method",
          arguments: earlyMaghrib)
    func earlyMaghribRefused(_ place: Case) throws {
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        // Adhan's Maghrib comes with the sun still up: its sunset is more than two minutes later, by the tests' sun.
        let sunset = try #require(place.sunset(after: adhan.maghrib), "the sun does not set after Adhan's Maghrib")
        let early = sunset.timeIntervalSince(adhan.maghrib)
        #expect(early > 2 * 60, "Adhan's Maghrib is \(early / 60) min before the sun sets")
        #expect(place.altitude(adhan.maghrib) > -Self.horizonAngle, "\(place.altitude(adhan.maghrib))°")
        let zone = try #require(TimeZone(identifier: place.zone))
        for method in Calculator.Method.allCases {
            #expect(Calculator().day(
                on: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: method
            ) == nil, "\(method): shown with Maghrib \(early / 60) min before the sun sets")
        }
    }

    /// The reviewer's 67.9°N day, read in full: Maghrib 3 h 54 min early with the sun about 11° up, and sunrise
    /// almost an hour after the sun rose.
    @Test("67.9°N, 17 Jul 2027: Adhan's Maghrib is hours early and its sunrise late, by the tests' sun")
    func theReviewersDay() throws {
        let place = Self.earlyMaghrib[0]
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        let sunset = try #require(place.sunset(after: adhan.maghrib))
        #expect(sunset.timeIntervalSince(adhan.maghrib) > 3.5 * 3_600)
        #expect(place.altitude(adhan.maghrib) > 10)
        let sunrise = try #require(SolarOracle.crossing(
            from: adhan.sunrise, angle: Self.horizonAngle, latitude: place.latitude, longitude: place.longitude,
            forward: false
        ))
        #expect(adhan.sunrise.timeIntervalSince(sunrise) > 45 * 60, "the sun rose at \(sunrise)")
    }

    /// On a day the sun only just sets, a Maghrib many minutes early can have the sun's centre a few hundredths of a
    /// degree above 50′ below the horizon: no margin on the altitude alone can tell it from a right Maghrib (which can
    /// be 0.13° off it at the equator, where the sun moves 0.25° a minute and the time is rounded to the minute).
    @Test("69.4°N, 18 May 2026: Maghrib 17 min early with the sun under 0.1° above the line")
    func earlyByMinutesOnTheLine() throws {
        let place = Self.earlyMaghrib[3]
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        let sunset = try #require(place.sunset(after: adhan.maghrib))
        #expect(sunset.timeIntervalSince(adhan.maghrib) > 15 * 60)
        #expect(place.altitude(adhan.maghrib) + Self.horizonAngle < 0.1, "\(place.altitude(adhan.maghrib))°")
        // An altitude check alone lets it through; the crossing check does not.
        let request = try place.request()
        #expect(abs(SunAltitude.degrees(at: adhan.maghrib, latitude: place.latitude, longitude: place.longitude)
            - Calculator.horizon) <= Calculator.horizonMargin)
        #expect(!Calculator.crossesTheHorizon(at: adhan.maghrib, rising: false, request))
    }

    /// The next sunrise is where Adhan's night ends, and the night sets Fajr and ʿIshaʾ wherever the twilight-angle
    /// rule does. Here today's sunrise and Maghrib are the sun's, but Adhan has no times for the next day (the sun
    /// stops setting the day after), so the night's end cannot be checked and the day is refused. (Measured, 8 Dec
    /// 2026: the sunrise Adhan ran this night to was about 3 min after the sun's.)
    @Test("69°N 177.5°E, 20 May 2027: sunrise and Maghrib are the sun's, but the night's end can't be checked: refused")
    func uncheckedNightRefused() throws {
        let place = Case(name: "69°N 177.5°E", latitude: 69, longitude: 177.5, zone: "Asia/Anadyr",
                         date: DateComponents(year: 2027, month: 5, day: 20))
        let request = try place.request()
        let adhan = try #require(Calculator.adhanRun(request))
        #expect(Calculator.crossesTheHorizon(at: adhan.sunrise, rising: true, request))
        #expect(Calculator.crossesTheHorizon(at: adhan.maghrib, rising: false, request))
        #expect(Calculator.nextSunrise(request) == nil)
        #expect(!Calculator.risesAndSetsWithTheSun(adhan, request))
        let zone = try #require(TimeZone(identifier: place.zone))
        #expect(Calculator().day(
            on: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        ) == nil)
    }

    /// The check on any one time, read against the tests' sun: a sunrise or Maghrib a few minutes off is not one.
    @Test("Toronto 29 Nov 2026: a sunrise, Maghrib or next sunrise moved 3 min or 30 min is not where the sun crosses")
    func movedTimesFail() throws {
        let place = Case(name: "Toronto", latitude: 43.6532, longitude: -79.3832, zone: "America/Toronto",
                         date: DateComponents(year: 2026, month: 11, day: 29))
        let request = try place.request()
        let adhan = try #require(Calculator.adhanRun(request))
        let next = try #require(Calculator.nextSunrise(request))
        for (instant, rising) in [(adhan.sunrise, true), (adhan.maghrib, false), (next, true)] {
            #expect(Calculator.crossesTheHorizon(at: instant, rising: rising, request))
            #expect(!Calculator.crossesTheHorizon(at: instant, rising: !rising, request))
            for minutes in [-30.0, -3, 3, 30] {
                #expect(!Calculator.crossesTheHorizon(at: instant.addingTimeInterval(minutes * 60), rising: rising,
                                                      request))
            }
        }
    }

    @Test("Toronto 29 Nov 2026: sunrise, Maghrib and the next sunrise are the sun's, so the day stands as Adhan has it")
    func torontoPasses() throws {
        let place = Case(name: "Toronto", latitude: 43.6532, longitude: -79.3832, zone: "America/Toronto",
                         date: DateComponents(year: 2026, month: 11, day: 29))
        let request = try place.request()
        let adhan = try #require(Calculator.adhanRun(request))
        #expect(Calculator.risesAndSetsWithTheSun(adhan, request))
    }
}

// MARK: The sweeps

extension AdhanHorizonTests {
    /// `SunAltitude` (the device's) against `SolarOracle` (the tests'): within this, per `SunAltitudeTests`.
    static let oracleSlack = AdhanAngleGuardTests.oracleSlack

    /// What a sweep found.
    struct Tally {
        /// Place-days shown, and those Adhan has times for that the sun check refused.
        var shown = 0
        var refused = 0
        /// Every place-day's times to the second, or its absence (`fingerprint(_:into:)`).
        var fingerprint = AdhanAsrTests.Fingerprint()
        var problems: [String] = []
    }

    /// One date at one place, on a fixed clock, by one method.
    struct PlaceDay {
        let date: DateComponents
        let latitude: Double
        let meridian: AdhanAsrTests.Meridian
        let method: Calculator.Method

        var label: String {
            "\(latitude)° \(meridian.longitude)° \(date.month ?? 0)/\(date.day ?? 0) \(method)"
        }

        var request: Calculator.Request? {
            Calculator.Request(
                date: date, latitude: latitude, longitude: meridian.longitude, timeZone: meridian.zone, method: method
            )
        }

        var shown: Calculator.Day? {
            Calculator().day(
                on: date, latitude: latitude, longitude: meridian.longitude, timeZone: meridian.zone, method: method
            )
        }
    }

    /// Judges one place-day. A day shown has its sunrise, its Maghrib and the next sunrise its night runs to where the
    /// tests' sun crosses 50′ below the horizon, within `crossingWindow` and `horizonMargin`. A day not shown that
    /// Adhan has times for is counted as refused when the sun check fails, and that is never at or below 60°.
    static func judge(_ placeDay: PlaceDay, into tally: inout Tally) {
        let shown = placeDay.shown
        fingerprint(shown, into: &tally.fingerprint)
        guard let request = placeDay.request else { return }
        guard let shown else {
            if let adhan = Calculator.adhanRun(request), !Calculator.risesAndSetsWithTheSun(adhan, request) {
                tally.refused += 1
                if abs(placeDay.latitude) <= 60 { tally.problems.append("\(placeDay.label): refused at or below 60°") }
            }
            return
        }
        tally.shown += 1
        judgeCrossing("sunrise", shown.sunrise, rising: true, placeDay, into: &tally)
        judgeCrossing("Maghrib", shown.maghrib, rising: false, placeDay, into: &tally)
        guard let next = Calculator.nextSunrise(request) else {
            tally.problems.append("\(placeDay.label): shown with no next sunrise")
            return
        }
        judgeCrossing("next sunrise", next, rising: true, placeDay, into: &tally)
    }

    /// The tests' sun at a shown sunrise or Maghrib: within the margin of 50′ below the horizon, and on the near side
    /// of it `crossingWindow` before and the far side after, so its own crossing is inside the window.
    static func judgeCrossing(
        _ name: String, _ instant: Date, rising: Bool, _ placeDay: PlaceDay, into tally: inout Tally
    ) {
        func beyond(_ offset: TimeInterval) -> Double {
            let altitude = SolarOracle.altitude(
                at: instant.addingTimeInterval(offset), latitude: placeDay.latitude,
                longitude: placeDay.meridian.longitude
            )
            return (altitude + horizonAngle) * (rising ? 1 : -1)
        }
        let here = beyond(0)
        if abs(here) > Calculator.horizonMargin + oracleSlack {
            tally.problems.append("\(placeDay.label) \(name): the sun is \(here)° from the line")
        }
        if beyond(-Calculator.crossingWindow) >= 0 || beyond(Calculator.crossingWindow) <= 0 {
            tally.problems.append("\(placeDay.label) \(name): the sun does not cross within the window")
        }
    }

    /// Adds a day (or its absence) to a fingerprint: every time to the second, and the note.
    static func fingerprint(_ day: Calculator.Day?, into fingerprint: inout AdhanAsrTests.Fingerprint) {
        guard let day else {
            fingerprint.add(0)
            return
        }
        fingerprint.add(1)
        for instant in [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi, day.maghrib, day.isha] {
            fingerprint.add(instant)
        }
        let note = day.highLatitude.map { ($0.fajr ? 2 : 0) + ($0.isha ? 4 : 0) + 1 } ?? 0
        fingerprint.add(Int64(note))
    }

    enum Hemisphere: String, CaseIterable, Sendable {
        case north, south
    }

    /// Fixed clocks, so no zone-data update can move a day: Edmonton's meridian on its standard time, and either side
    /// of the date line on UTC+12 (Anadyr, and the Lau Islands on Fiji's clock).
    static let fineMeridians = [
        AdhanAsrTests.Meridian(longitude: -113.4938, hours: -7),
        AdhanAsrTests.Meridian(longitude: 177.5, hours: 12),
        AdhanAsrTests.Meridian(longitude: -178.8, hours: 12),
    ]

    static let fineLatitudes = (0...50).map { 60 + Double($0) / 5 }

    /// The months polar day begins and ends in 2027: May to August in the north; November to February in the south.
    static func fineDates(_ hemisphere: Hemisphere) -> [DateComponents] {
        let months = hemisphere == .north ? [5, 6, 7, 8] : [1, 2, 11, 12]
        return AdhanAsrTests.dates.filter { months.contains($0.month ?? 0) }
    }

    static func fineSweep(_ hemisphere: Hemisphere, _ method: Calculator.Method) -> Tally {
        var tally = Tally()
        for latitude in fineLatitudes.map({ hemisphere == .north ? $0 : -$0 }) {
            for meridian in fineMeridians {
                for date in fineDates(hemisphere) {
                    judge(PlaceDay(date: date, latitude: latitude, meridian: meridian, method: method), into: &tally)
                }
            }
        }
        return tally
    }

    /// Recorded from the calculator before the sun check (975cbdb, 8 Dec 2026) by replaying these sweeps in a
    /// measurement harness: its times on each day this calculator shows, and 0 for each day it does not. So every day
    /// shown here is the day 975cbdb showed, to the second, note and all; the harness also found no day newly shown
    /// and none differing. Never edited to make the test pass.
    static let beforeTheCheck: [String: UInt64] = [
        "north karachi": 0x8d86_455a_6210_9f69, "north isna": 0x5be0_a09b_2aaa_53c2,
        "north muslimWorldLeague": 0x16f2_4a58_1801_4d25, "north ummAlQura": 0x0992_342a_aeca_1290,
        "north egyptian": 0x7fb9_0a8b_f394_94ee,
        "south karachi": 0x3786_4a6b_fe3a_7aee, "south isna": 0xd674_fd8f_eba2_0c62,
        "south muslimWorldLeague": 0xe1f8_a554_a234_c56e, "south ummAlQura": 0x048d_9ff1_b868_9da4,
        "south egyptian": 0xcdfe_d06c_933f_3ed1,
        "world karachi": 0xf9c5_4644_6610_961e, "world isna": 0xa5fd_08d1_8e2f_921e,
        "world muslimWorldLeague": 0x56ab_da67_bdfa_d2a0, "world ummAlQura": 0x3a10_17cc_0a6d_0fe9,
        "world egyptian": 0x5c92_c0ee_bda9_634b,
    ]

    /// Days each sweep refuses for the sun check, the same for every method (the check reads no method): each was
    /// shown before the check in the fine sweeps; 37 of the world sweep's were (the others had no times already).
    static let refused: [String: Int] = ["north": 402, "south": 385, "world": 52]

    @Test("60° to 70° N and S by 0.2°, the months polar day begins and ends, three meridians: shown days are the sun's",
          arguments: Hemisphere.allCases, Calculator.Method.allCases)
    func fine(hemisphere: Hemisphere, method: Calculator.Method) {
        let tally = Self.fineSweep(hemisphere, method)
        #expect(tally.problems.isEmpty, "\(tally.problems.count) problems, first: \(tally.problems.prefix(5))")
        #expect(tally.refused == Self.refused[hemisphere.rawValue], "\(tally.refused) refused")
        #expect(tally.shown > 20 * tally.refused, "\(tally.shown) shown, \(tally.refused) refused")
        #expect(tally.fingerprint.value == Self.beforeTheCheck["\(hemisphere) \(method)"], "\(tally.fingerprint)")
    }

    static let worldLatitudes = Array(stride(from: -88.0, through: 88.0, by: 4))

    /// Every fourteenth day of 2027.
    static let worldDates = stride(from: 0, to: AdhanAsrTests.dates.count, by: 14).map { AdhanAsrTests.dates[$0] }

    @Test("88°S to 88°N by 4°, five meridians, every 14th day of 2027: shown days are the sun's; none refused ≤ 60°",
          arguments: Calculator.Method.allCases)
    func world(method: Calculator.Method) {
        var tally = Tally()
        for latitude in Self.worldLatitudes {
            for meridian in AdhanAsrTests.meridians {
                for date in Self.worldDates {
                    Self.judge(PlaceDay(date: date, latitude: latitude, meridian: meridian, method: method),
                               into: &tally)
                }
            }
        }
        #expect(tally.problems.isEmpty, "\(tally.problems.count) problems, first: \(tally.problems.prefix(5))")
        #expect(tally.refused == Self.refused["world"], "\(tally.refused) refused")
        #expect(tally.shown > 4_500, "\(tally.shown) shown")
        #expect(tally.fingerprint.value == Self.beforeTheCheck["world \(method)"], "\(tally.fingerprint)")
    }
}
