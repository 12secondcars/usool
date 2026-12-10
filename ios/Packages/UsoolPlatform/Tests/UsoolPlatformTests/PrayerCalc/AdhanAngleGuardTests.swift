import Foundation
import Testing
@testable import UsoolPlatform

/// The doubt review of H-36 (b), 7 Dec 2026. On the first nights the sun only just reaches a method's ʿIshaʾ angle,
/// Adhan's one-step solution for that angle can put ʿIshaʾ well before the sun gets there, and because that is earlier
/// than the twilight-angle rule's limit, Adhan keeps it. The device checks each Fajr and ʿIshaʾ that Adhan worked out
/// from an angle against the sun, and where the sun is more than `angleMargin` short of the angle it shows the rule's
/// limit instead (Maghrib plus angle/60 of the night, or sunrise less it), with the note.
@Suite("Adhan's angle solutions checked against the sun (doubt review, 7 Dec 2026)")
struct AdhanAngleGuardTests {
    typealias Calculator = AdhanPrayerCalculator
    let calculator = AdhanPrayerCalculator()

    struct Place: Sendable, CustomTestStringConvertible {
        let name: String
        let latitude: Double
        let longitude: Double
        let zone: String
        let date: DateComponents
        let method: AdhanPrayerCalculator.Method
        var testDescription: String { name }

        var nextDate: DateComponents {
            var next = date
            next.day = (date.day ?? 0) + 1
            return next
        }

        var timeZone: TimeZone { TimeZone(identifier: zone)! }

        func request() throws -> AdhanPrayerCalculator.Request {
            try #require(AdhanPrayerCalculator.Request(
                date: date, latitude: latitude, longitude: longitude, timeZone: timeZone, method: method
            ))
        }

        func day(_ date: DateComponents) throws -> AdhanPrayerCalculator.Day {
            try #require(AdhanPrayerCalculator().day(
                on: date, latitude: latitude, longitude: longitude, timeZone: timeZone, method: method
            ))
        }

        func altitude(_ instant: Date) -> Double {
            SolarOracle.altitude(at: instant, latitude: latitude, longitude: longitude)
        }
    }

    // MARK: The reviewer's cases

    static let pinned = [
        Place(name: "Iqaluit 63.7°N, ISNA, 24 Aug 2027", latitude: 63.7467, longitude: -68.5170,
              zone: "America/Iqaluit", date: DateComponents(year: 2027, month: 8, day: 24), method: .isna),
        Place(name: "58°N, Egyptian, 14 Aug 2027", latitude: 58, longitude: -68.5170, zone: "America/Iqaluit",
              date: DateComponents(year: 2027, month: 8, day: 14), method: .egyptian),
        Place(name: "Berlin area 52.36°N, Muslim World League, 20 Jul 2029", latitude: 52.36, longitude: 13.4050,
              zone: "Europe/Berlin", date: DateComponents(year: 2029, month: 7, day: 20), method: .muslimWorldLeague),
    ]

    @Test("Where Adhan put ʿIshaʾ before the sun reached the angle, ʿIshaʾ is the rule's limit, with the note",
          arguments: pinned)
    func ishaIsTheRulesLimit(_ place: Place) throws {
        let angle = try #require(AdhanTwilightAngleTests.angles(place.method).isha)
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        // Adhan's own ʿIshaʾ: unnoted, with the sun more than 2° short of the angle.
        #expect(adhan.highLatitude?.isha != true)
        #expect(place.altitude(adhan.isha) > -angle + 2, "the sun at Adhan's ʿIshaʾ: \(place.altitude(adhan.isha))°")

        let today = try place.day(place.date)
        let tomorrow = try place.day(place.nextDate)
        let night = tomorrow.sunrise.timeIntervalSince(today.maghrib)
        let limit = today.maghrib.addingTimeInterval(angle / 60 * night)
        // Three times each rounded to the minute: up to 30 s each, plus a fraction of the night's minute.
        #expect(abs(today.isha.timeIntervalSince(limit)) <= 90, "ʿIshaʾ \(today.isha), the rule's limit \(limit)")
        #expect(today.highLatitude?.rule == .twilightAngle)
        #expect(today.highLatitude?.isha == true)
        // The sun first gets to the angle after the limit, so the rule, applied to the sun, gives the limit.
        let reached = SolarOracle.crossing(
            from: today.maghrib, angle: angle, latitude: place.latitude, longitude: place.longitude, forward: true
        )
        #expect((reached ?? .distantFuture) > today.isha)
        // Nothing else moved (ʿAsr is not Adhan's: `AsrSolver`).
        #expect([today.fajr, today.sunrise, today.zuhr, today.maghrib]
            == [adhan.fajr, adhan.sunrise, adhan.zuhr, adhan.maghrib])
        #expect(today.highLatitude?.fajr == (adhan.highLatitude?.fajr ?? false))
    }

    /// Found by a wider scan than the review's (every 0.1° from 30° to 66° north and south, 2026 to 2035): Adhan's
    /// Fajr misses too, on the first mornings the sun only just reaches the angle. 18 Fajr days against 471 ʿIshaʾ.
    static let fajrMiss = Place(
        name: "49.1°N, Muslim World League, 4 Jul 2035", latitude: 49.1, longitude: -68.5170, zone: "America/Iqaluit",
        date: DateComponents(year: 2035, month: 7, day: 4), method: .muslimWorldLeague
    )

    @Test("Where Adhan put Fajr where the sun was well short of the angle, Fajr is the rule's limit, with the note")
    func fajrIsTheRulesLimit() throws {
        let place = Self.fajrMiss
        let angle = AdhanTwilightAngleTests.angles(place.method).fajr
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        #expect(adhan.highLatitude?.fajr != true)
        #expect(place.altitude(adhan.fajr) > -angle + 2, "the sun at Adhan's Fajr: \(place.altitude(adhan.fajr))°")

        let today = try place.day(place.date)
        let tomorrow = try place.day(place.nextDate)
        // Adhan's night for a day's Fajr is that day's Maghrib to the next sunrise.
        let night = tomorrow.sunrise.timeIntervalSince(today.maghrib)
        let limit = today.sunrise.addingTimeInterval(-angle / 60 * night)
        #expect(abs(today.fajr.timeIntervalSince(limit)) <= 90, "Fajr \(today.fajr), the rule's limit \(limit)")
        #expect(today.highLatitude?.rule == .twilightAngle)
        #expect(today.highLatitude?.fajr == true)
        // The sun last gets to the angle before the limit, so the rule, applied to the sun, gives the limit.
        let reached = SolarOracle.crossing(
            from: today.sunrise, angle: angle, latitude: place.latitude, longitude: place.longitude, forward: false
        )
        #expect((reached ?? .distantPast) < today.fajr)
        #expect([today.sunrise, today.zuhr, today.maghrib, today.isha]
            == [adhan.sunrise, adhan.zuhr, adhan.maghrib, adhan.isha])
        #expect(today.highLatitude?.isha == (adhan.highLatitude?.isha ?? false))
    }

    /// The doubt review of 8 Dec 2026: Adhan's one-step solution can land on the wrong night. Here its ʿIshaʾ is 01:25
    /// on the morning of the same date, where the sun crossed the angle the night before, so the sun is at the angle
    /// and the check on the angle alone keeps it, twenty hours before Maghrib. An unnoted ʿIshaʾ that is not after
    /// Maghrib, or Fajr that is not before sunrise, now counts as missed, and becomes the rule's limit, noted.
    static let wrongNight = Place(
        name: "61°S 176.5°W on Chatham Islands time, Egyptian, 20 Feb 2036", latitude: -61, longitude: -176.5,
        zone: "Pacific/Chatham", date: DateComponents(year: 2036, month: 2, day: 20), method: .egyptian
    )

    @Test("Where Adhan put ʿIshaʾ on the night before Maghrib, with the sun at the angle, ʿIshaʾ is the rule's limit")
    func wrongNightIshaIsTheRulesLimit() throws {
        let place = Self.wrongNight
        let angle = try #require(AdhanTwilightAngleTests.angles(place.method).isha)
        let adhan = try #require(Calculator.adhanRun(try place.request()))
        // Adhan's own ʿIshaʾ: unnoted, the sun at the angle, and before Maghrib.
        #expect(adhan.highLatitude?.isha != true)
        #expect(abs(place.altitude(adhan.isha) + angle) < 0.3, "the sun at it: \(place.altitude(adhan.isha))°")
        #expect(adhan.isha < adhan.maghrib)

        let today = try place.day(place.date)
        let tomorrow = try place.day(place.nextDate)
        let night = tomorrow.sunrise.timeIntervalSince(today.maghrib)
        let limit = today.maghrib.addingTimeInterval(angle / 60 * night)
        #expect(abs(today.isha.timeIntervalSince(limit)) <= 90, "ʿIshaʾ \(today.isha), the rule's limit \(limit)")
        #expect(today.isha > today.maghrib)
        #expect(today.highLatitude?.isha == true)
        // The sun does not get to the angle that night before the limit, so the rule, applied to the sun, gives it.
        let reached = SolarOracle.crossing(
            from: today.maghrib, angle: angle, latitude: place.latitude, longitude: place.longitude, forward: true
        )
        #expect((reached ?? .distantFuture) > today.isha)
        #expect([today.fajr, today.sunrise, today.zuhr, today.maghrib]
            == [adhan.fajr, adhan.sunrise, adhan.zuhr, adhan.maghrib])
        #expect(today.highLatitude?.fajr == (adhan.highLatitude?.fajr ?? false))
    }

    /// The rule's limit needs the next sunrise. On the last day before the sun stops setting (or rising), Adhan has
    /// times for the day but none for the next, so a missed angle cannot be replaced: the day is refused, as
    /// `day(on:)` refuses any day it cannot work out, rather than shown with a time the sun has not reached. Adhan
    /// gave no such day a missed angle in any sweep, so this run is made by hand.
    @Test("A missed angle on a day whose next day has no times: refused, not shown")
    func refusedWithoutTheNextSunrise() throws {
        let zone = try #require(TimeZone(identifier: "America/Iqaluit"))
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        let dates = (0...365).map {
            utc.dateComponents([.year, .month, .day], from: start.addingTimeInterval(Double($0) * 86_400))
        }
        func request(_ date: DateComponents) -> Calculator.Request? {
            Calculator.Request(date: date, latitude: 66, longitude: -68.5170, timeZone: zone, method: .isna)
        }
        let edge = try #require(zip(dates, dates.dropFirst()).first { today, next in
            request(today).flatMap { Calculator.adhanRun($0) } != nil
                && request(next).flatMap { Calculator.adhanRun($0) } == nil
        }?.0, "no day at 66°N in 2027 is followed by one without times")
        let today = try #require(request(edge))
        let adhan = try #require(Calculator.adhanRun(today))
        #expect(Calculator.limits(today) == nil)
        // As it stands, the guard has nothing to replace.
        #expect(Calculator.guarded(adhan, today) == adhan)
        // ʿIshaʾ five minutes after Maghrib, the sun barely below the horizon, and no note.
        let missed = Calculator.Run(
            fajr: adhan.fajr, sunrise: adhan.sunrise, zuhr: adhan.zuhr, maghrib: adhan.maghrib,
            isha: adhan.maghrib.addingTimeInterval(5 * 60), highLatitude: nil
        )
        #expect(Calculator.guarded(missed, today) == nil)
    }
}

// MARK: The sweep

extension AdhanAngleGuardTests {
    /// What the sweep found for one method.
    struct Sweep {
        var days = 0
        /// Prayers the guard replaced with the rule's limit, labelled.
        var moved: [String] = []
        /// Unnoted prayers with the sun at the angle (within 0.3°), left exactly as Adhan gave them.
        var keptAtAngle = 0
        /// Days Adhan gave out of order that the guard put in order.
        var putInOrder: [String] = []
        /// Times the rule set that were compared with `limits` to the second.
        var limitsChecked = 0
        var problems: [String] = []
    }

    /// One prayer of one day: Adhan's time and the device's, whether each is noted, and the method's angle.
    struct Judged {
        let label: String
        let adhan: Date
        let shown: Date
        let adhanNoted: Bool
        let shownNoted: Bool
        let angle: Double
        let morning: Bool
    }

    /// `SunAltitude` (the guard's) against `SolarOracle` (the tests'): within this, per `SunAltitudeTests`.
    static let oracleSlack = 0.02

    static let sweepLatitudes = stride(from: 40.0, through: 66.0, by: 0.5).flatMap { [$0, -$0] }

    /// Each latitude's places, on their own clocks: Iqaluit's or Punta Arenas's meridian, and at whole degrees one by
    /// the date line.
    static func sweepPlaces(_ latitude: Double) -> [(longitude: Double, zone: String)] {
        let own = latitude > 0 ? (-68.5170, "America/Iqaluit") : (-70.9171, "America/Punta_Arenas")
        return latitude.rounded() == latitude ? [own, (177.5, "Asia/Anadyr")] : [own]
    }

    @Test("Every day of 2027, 40° to 66° N and S: no unnoted Fajr or ʿIshaʾ off the angle or on the wrong night",
          arguments: AdhanPrayerCalculator.Method.allCases)
    func sweep(method: AdhanPrayerCalculator.Method) throws {
        let found = try Self.sweep(method)
        #expect(found.problems.isEmpty, "\(found.problems.count) problems, first: \(found.problems.prefix(5))")
        #expect(found.days > 55_000, "\(found.days) days")
        #expect(found.keptAtAngle > 20_000, "\(found.keptAtAngle) kept at the angle")
        #expect(found.limitsChecked > 5_000, "\(found.limitsChecked) rule times checked against limits()")
        // The sweep meets the defect: each method with an ʿIshaʾ angle has days whose ʿIshaʾ the guard replaced.
        #expect(AdhanTwilightAngleTests.angles(method).isha == nil || !found.moved.isEmpty, "nothing replaced")
    }

    static func sweep(_ method: AdhanPrayerCalculator.Method) throws -> Sweep {
        let angles = AdhanTwilightAngleTests.angles(method)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        var sweep = Sweep()
        for latitude in sweepLatitudes {
            for (longitude, zoneName) in sweepPlaces(latitude) {
                let zone = try #require(TimeZone(identifier: zoneName))
                for offset in 0..<365 {
                    let instant = start.addingTimeInterval(Double(offset) * 86_400)
                    let date = utc.dateComponents([.year, .month, .day], from: instant)
                    let place = Place(
                        name: "\(latitude)° \(longitude)° \(date.month ?? 0)/\(date.day ?? 0)", latitude: latitude,
                        longitude: longitude, zone: zoneName, date: date, method: method
                    )
                    guard let request = Calculator.Request(
                              date: date, latitude: latitude, longitude: longitude, timeZone: zone, method: method
                          ),
                          let adhan = Calculator.adhanRun(request)
                    else { continue }
                    sweep.days += 1
                    try judgeDay(place, request: request, adhan: adhan, angles: angles, into: &sweep)
                }
            }
        }
        return sweep
    }

    static func inOrder(_ run: Calculator.Run) -> Bool {
        let order = [run.fajr, run.sunrise, run.zuhr, run.maghrib, run.isha]
        return zip(order, order.dropFirst()).allSatisfy { $0 < $1 }
    }

    static func judgeDay(
        _ place: Place, request: Calculator.Request, adhan: Calculator.Run,
        angles: (fajr: Double, isha: Double?), into sweep: inout Sweep
    ) throws {
        let label = place.name
        guard let shown = Calculator.guarded(adhan, request) else {
            sweep.problems.append("\(label): refused")
            return
        }
        // The guard moves only Fajr and ʿIshaʾ.
        if [shown.sunrise, shown.zuhr, shown.maghrib] != [adhan.sunrise, adhan.zuhr, adhan.maghrib] {
            sweep.problems.append("\(label): a time other than Fajr or ʿIshaʾ moved")
        }
        if inOrder(adhan), !inOrder(shown) {
            sweep.problems.append("\(label): the guard put the day out of order")
        } else if !inOrder(adhan), inOrder(shown) {
            sweep.putInOrder.append(label)
        }
        // Needed only where the rule set a time or the guard replaced one.
        let limits = adhan.highLatitude == nil && shown.highLatitude == nil ? nil : Calculator.limits(request)
        let fajr = Judged(
            label: "\(label) Fajr", adhan: adhan.fajr, shown: shown.fajr,
            adhanNoted: adhan.highLatitude?.fajr == true, shownNoted: shown.highLatitude?.fajr == true,
            angle: angles.fajr, morning: true
        )
        try judge(fajr, place: place, limits: limits, from: adhan, into: &sweep)
        guard let ishaAngle = angles.isha else {
            // ʿIshaʾ an interval after Maghrib (Umm al-Qura): never the rule's, never moved.
            if shown.isha != adhan.isha || shown.highLatitude?.isha == true {
                sweep.problems.append("\(label) ʿIshaʾ: an interval after Maghrib, moved or noted")
            }
            return
        }
        let isha = Judged(
            label: "\(label) ʿIshaʾ", adhan: adhan.isha, shown: shown.isha,
            adhanNoted: adhan.highLatitude?.isha == true, shownNoted: shown.highLatitude?.isha == true,
            angle: ishaAngle, morning: false
        )
        try judge(isha, place: place, limits: limits, from: adhan, into: &sweep)
    }

    /// The rule's limit for the prayer: nil on the last day before polar day or night, when Adhan has no times for
    /// the next day.
    static func limit(_ prayer: Judged, _ limits: Calculator.Limits?) -> Date? {
        limits.flatMap { prayer.morning ? $0.fajr : $0.isha }
    }

    /// How far short of the angle the sun is at `instant`, by the oracle, in degrees (negative: past it).
    static func short(_ prayer: Judged, at instant: Date, _ place: Place) -> Double {
        place.altitude(instant) + prayer.angle
    }

    /// The rule applied to the sun itself: for Fajr the later of the sun's time and the rule's limit, for ʿIshaʾ the
    /// earlier.
    static func intended(_ prayer: Judged, limit: Date, place: Place, from adhan: Calculator.Run) -> Date {
        let reached = SolarOracle.crossing(
            from: prayer.morning ? adhan.sunrise : adhan.maghrib, angle: prayer.angle, latitude: place.latitude,
            longitude: place.longitude, forward: !prayer.morning
        )
        return prayer.morning ? max(reached ?? .distantPast, limit) : min(reached ?? .distantFuture, limit)
    }

    static func judge(
        _ prayer: Judged, place: Place, limits: Calculator.Limits?, from adhan: Calculator.Run,
        into sweep: inout Sweep
    ) throws {
        // A wrong solution can land within the minute of the limit, so the guard may change only the note.
        if prayer.shown != prayer.adhan || prayer.shownNoted != prayer.adhanNoted {
            try judgeMoved(prayer, place: place, limits: limits, from: adhan, into: &sweep)
        } else {
            judgeKept(prayer, place: place, limits: limits, from: adhan, into: &sweep)
        }
    }

    /// Whether a Fajr is not before sunrise, or an ʿIshaʾ not after Maghrib: on the wrong night.
    static func onTheWrongNight(_ prayer: Judged, at instant: Date, _ adhan: Calculator.Run) -> Bool {
        prayer.morning ? instant >= adhan.sunrise : instant <= adhan.maghrib
    }

    /// A time the guard replaced: Adhan's was unnoted, with the sun more than the margin short or on the wrong night,
    /// and the device's is the rule's limit, noted, and the rule applied to the sun itself.
    static func judgeMoved(
        _ prayer: Judged, place: Place, limits: Calculator.Limits?, from adhan: Calculator.Run,
        into sweep: inout Sweep
    ) throws {
        let label = prayer.label
        sweep.moved.append(label)
        if prayer.adhanNoted { sweep.problems.append("\(label): moved a time the rule set") }
        let wasShort = short(prayer, at: prayer.adhan, place)
        if wasShort <= Calculator.angleMargin - oracleSlack, !onTheWrongNight(prayer, at: prayer.adhan, adhan) {
            sweep.problems.append("\(label): moved, though the sun was only \(wasShort)° short at Adhan's time")
        }
        if !prayer.shownNoted { sweep.problems.append("\(label): moved without the note") }
        let ruleLimit = try #require(limit(prayer, limits), "\(label): moved, with no limits to move to")
        if prayer.shown != ruleLimit { sweep.problems.append("\(label): moved, but not to the rule's limit") }
        let fromIntended = prayer.shown.timeIntervalSince(intended(prayer, limit: ruleLimit, place: place, from: adhan))
        if abs(fromIntended) > 90 {
            sweep.problems.append("\(label): \(fromIntended) s from the rule applied to the sun")
        }
    }

    /// A time the guard left, note and all: a time the rule set is `limits` to the second; any other time is on its
    /// own night and has the sun no more than the margin from the angle, neither short of it nor past it (an early
    /// Fajr or a late ʿIshaʾ).
    static func judgeKept(
        _ prayer: Judged, place: Place, limits: Calculator.Limits?, from adhan: Calculator.Run, into sweep: inout Sweep
    ) {
        let label = prayer.label
        let isShort = short(prayer, at: prayer.shown, place)
        if prayer.adhanNoted {
            guard let limit = limit(prayer, limits) else { return }
            sweep.limitsChecked += 1
            if prayer.adhan != limit { sweep.problems.append("\(label): Adhan's rule time is not limits()") }
        } else if onTheWrongNight(prayer, at: prayer.shown, adhan) {
            sweep.problems.append("\(label): on the wrong night, unnoted")
        } else if isShort > Calculator.angleMargin + oracleSlack {
            sweep.problems.append("\(label): the sun is \(isShort)° short of the angle, unnoted")
        } else if isShort < -(Calculator.angleMargin + oracleSlack) {
            sweep.problems.append("\(label): the sun is \(-isShort)° past the angle, unnoted")
        } else if abs(isShort) <= 0.3 {
            sweep.keptAtAngle += 1
        }
    }
}
