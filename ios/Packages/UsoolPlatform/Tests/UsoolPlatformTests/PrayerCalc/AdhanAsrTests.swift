import Foundation
import Testing
@testable import UsoolPlatform

/// The shadow rule worked out on the tests' own sun (`SolarOracle`, NOAA's equations), so the device's ʿAsr is judged
/// by astronomy it does not share. The rule is the device's, not the tests' to judge: ʿAsr begins when an object's
/// shadow is `factor` times its length plus its noon shadow (factor 1, and 2 by the Hanafi reckoning). The judge
/// measures shadows (cot of the sun's altitude) where the device compares altitudes, and finds noon by a 2 min scan
/// narrowed by thirds and ʿAsr by 10 min steps then halving, where the device uses other searches.
extension SolarOracle {
    struct Noon {
        let instant: Date
        let altitude: Double
    }

    /// The sun's highest point within 30 min of `near`: scanned every 2 min, then narrowed by thirds to under a
    /// second (the sun's altitude is flat there, so its noon altitude is exact to far better than 0.0001°).
    static func noon(near: Date, latitude: Double, longitude: Double) -> Noon {
        func height(_ seconds: Double) -> Double {
            altitude(at: Date(timeIntervalSince1970: seconds), latitude: latitude, longitude: longitude)
        }
        let center = near.timeIntervalSince1970
        var best = (seconds: center - 1_800, height: height(center - 1_800))
        for step in -14...15 {
            let seconds = center + Double(step) * 120
            let here = height(seconds)
            if here > best.height { best = (seconds, here) }
        }
        var (low, high) = (best.seconds - 120, best.seconds + 120)
        for _ in 0..<16 {
            let (left, right) = (low + (high - low) / 3, high - (high - low) / 3)
            if height(left) < height(right) { low = left } else { high = right }
        }
        let instant = (low + high) / 2
        return Noon(instant: Date(timeIntervalSince1970: instant), altitude: height(instant))
    }

    /// An object's shadow in lengths of the object when the sun is `altitude` degrees up; infinite at or below the
    /// horizon.
    static func shadow(altitude: Double) -> Double {
        altitude > 0 ? 1 / tan(altitude * Double.pi / 180) : .infinity
    }

    /// The first instant after `noon` at which the shadow is `factor` lengths longer than the noon shadow: stepped
    /// 10 min at a time, then halved 20 times (under 1 ms). Nil when the sun is not above the horizon at noon, so
    /// there is no noon shadow, or when the shadow does not get that long within 18 hours.
    static func asr(factor: Double, noon: Noon, latitude: Double, longitude: Double) -> Date? {
        guard noon.altitude > 0 else { return nil }
        let length = factor + shadow(altitude: noon.altitude)
        func reached(_ instant: Date) -> Bool {
            shadow(altitude: altitude(at: instant, latitude: latitude, longitude: longitude)) >= length
        }
        var before = noon.instant
        for _ in 0..<(18 * 6) {
            var after = before.addingTimeInterval(600)
            guard reached(after) else {
                before = after
                continue
            }
            for _ in 0..<20 {
                let middle = Date(
                    timeIntervalSince1970: (before.timeIntervalSince1970 + after.timeIntervalSince1970) / 2
                )
                if reached(middle) { after = middle } else { before = middle }
            }
            return after
        }
        return nil
    }
}

/// H-36, measured 7 Dec 2026 against an independent ephemeris: Adhan's one-step ʿAsr (`SolarTime.afternoon`, the sun's
/// declination at 0h UTC) is minutes early or late at higher latitudes (in the north, early from October to December
/// and late from January to March), and at 66° can land before Zuhr. The device now solves the same shadow rule for
/// the instant against the sun (`AsrSolver`) and rounds it as Adhan rounds its other times. Nothing else about the day
/// changes.
@Suite("ʿAsr solved against the sun, judged by an independent sun (H-36, 7 Dec 2026)")
struct AdhanAsrTests {
    typealias Calculator = AdhanPrayerCalculator

    /// How far apart the device's sun (`SunAltitude`) and the judge's (`SolarOracle`) may put the same ʿAsr. Over the
    /// sweep below they are 3.04 s apart at most, the device's earlier (spike of 7 Dec 2026; against PyEphem the
    /// device's solve was 1.2 s early to 3.8 s late, so most of the gap is the judge's). A time rounded down to its
    /// minute, as Adhan rounds, can therefore read up to 30 s plus this before the judge's instant.
    static let judgeSlack: TimeInterval = 4

    /// The device's ʿAsr for a shadow factor: 1, or 2 by the Hanafi reckoning.
    static func shown(_ day: Calculator.Day, factor: Int) -> Date {
        factor == 1 ? day.asr : day.asrHanafi
    }

    struct Pinned: Sendable, CustomTestStringConvertible {
        let name: String
        let latitude: Double
        let longitude: Double
        let zone: String
        let date: DateComponents
        var testDescription: String { name }
    }

    /// The recorded cities where the phone's ʿAsr was furthest from the sun (H-36), and Toronto (H-30).
    static let pinned = [
        Pinned(name: "Iqaluit 2026-11-29", latitude: 63.7467, longitude: -68.5170, zone: "America/Iqaluit",
               date: DateComponents(year: 2026, month: 11, day: 29)),
        Pinned(name: "Iqaluit 2027-11-07", latitude: 63.7467, longitude: -68.5170, zone: "America/Iqaluit",
               date: DateComponents(year: 2027, month: 11, day: 7)),
        Pinned(name: "Edmonton 2026-11-29", latitude: 53.5461, longitude: -113.4938, zone: "America/Edmonton",
               date: DateComponents(year: 2026, month: 11, day: 29)),
        Pinned(name: "Vancouver 2027-11-07", latitude: 49.2827, longitude: -123.1207, zone: "America/Vancouver",
               date: DateComponents(year: 2027, month: 11, day: 7)),
        Pinned(name: "Toronto 2026-11-29", latitude: 43.6532, longitude: -79.3832, zone: "America/Toronto",
               date: DateComponents(year: 2026, month: 11, day: 29)),
    ]

    /// In general the shown ʿAsr can be up to about 32 s before the sun's: 30 s from rounding to the minute and about
    /// 2 s from the device's sun (30.3 s at most against PyEphem over 90,945 place-days, doubt review of 8 Dec 2026).
    /// On these five it is within 30 s either way.
    @Test("Pinned cities, both shadow factors: the shown ʿAsr is within 30 s of the sun's either way",
          arguments: pinned, [1, 2])
    func pinnedCities(_ place: Pinned, factor: Int) throws {
        let zone = try #require(TimeZone(identifier: place.zone))
        let day = try #require(Calculator().day(
            on: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        ))
        let noon = SolarOracle.noon(near: day.zuhr, latitude: place.latitude, longitude: place.longitude)
        let judge = try #require(SolarOracle.asr(
            factor: Double(factor), noon: noon, latitude: place.latitude, longitude: place.longitude
        ))
        let shown = Self.shown(day, factor: factor)
        let gap = shown.timeIntervalSince(judge)
        let reading = "shown \(clockText(shown, zone: place.zone)), the sun's \(judge) (\(gap) s)"
        #expect(gap >= -30, "more than 30 s early: \(reading)")
        #expect(abs(gap) <= 30, "\(reading)")
    }

    /// The doubt review of 8 Dec 2026 found 4 of 506,792 place-days whose ʿAsr was a minute apart between Umm al-Qura
    /// and the other methods. The solver's search for the sun's highest point started from each method's own Zuhr,
    /// which is a minute later for the four presets that add one, and where the sun reaches the target within a
    /// millisecond of half past a minute that was enough to round it the other way. Here the sun reaches the Hanafi
    /// target at 23:40:30.000 UTC.
    @Test("34°N 113.5°W, 17 Feb 2028: ʿAsr and Hanafi ʿAsr are the same for every method")
    func sameForEveryMethod() throws {
        let zone = try #require(TimeZone(identifier: "America/Edmonton"))
        let date = DateComponents(year: 2028, month: 2, day: 17)
        var days: [Calculator.Day] = []
        for method in Calculator.Method.allCases {
            days.append(try #require(Calculator().day(
                on: date, latitude: 34, longitude: -113.4938, timeZone: zone, method: method
            )))
        }
        #expect(Set(days.map(\.asr)).count == 1, "\(days.map(\.asr))")
        #expect(Set(days.map(\.asrHanafi)).count == 1, "\(days.map(\.asrHanafi))")
    }
}

// MARK: The sweep

extension AdhanAsrTests {
    /// A longitude and the fixed clock it keeps: west of the date line on UTC+13 (as Apia), near it on UTC+12, and
    /// three others. Fixed offsets, so no zone-data update can move a day.
    struct Meridian: Sendable {
        let longitude: Double
        let hours: Int
        var zone: TimeZone { TimeZone(secondsFromGMT: hours * 3_600)! }
    }

    static let meridians = [
        Meridian(longitude: -171.75, hours: 13), Meridian(longitude: -68.5170, hours: -5),
        Meridian(longitude: 0, hours: 0), Meridian(longitude: 100, hours: 7), Meridian(longitude: 179.5, hours: 12),
    ]

    static let sweepLatitudes = Array(stride(from: -66.0, through: 66.0, by: 3))

    /// Every civil date of 2027.
    static let dates: [DateComponents] = {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = utc.date(from: DateComponents(year: 2027, month: 1, day: 1))!
        return (0..<365).map {
            utc.dateComponents([.year, .month, .day], from: start.addingTimeInterval(Double($0) * 86_400))
        }
    }()

    struct Tally {
        /// Place-days with times, and the ʿAsr times judged (two for each).
        var placeDays = 0
        var judged = 0
        var problems: [String] = []
    }

    /// Methods differ in Zuhr by a preset minute (none for Umm al-Qura, one for the other four). ʿAsr's search for
    /// noon starts from the day's mean solar noon, which no method moves (`Calculator.asrSolver`), and these two check
    /// that it does not depend on the method. Each method's days are put in order over the same sweep by
    /// `everyDayInOrderAndUnchanged`.
    static let zuhrPresets: [Calculator.Method] = [.isna, .ummAlQura]

    @Test("Every day of 2027, 66°S to 66°N, five meridians: ʿAsr by the sun, between Zuhr and Maghrib, same by method",
          arguments: sweepLatitudes)
    func sweep(latitude: Double) throws {
        let tally = Self.sweep(latitude: latitude)
        #expect(tally.problems.isEmpty, "\(tally.problems.count) problems, first: \(tally.problems.prefix(5))")
        // Both factors are judged on every place-day with times, and only around midsummer at 66° are there none.
        #expect(tally.judged == 2 * tally.placeDays, "\(tally.judged) judged on \(tally.placeDays) place-days")
        #expect(tally.placeDays >= Self.meridians.count * (Self.dates.count - 60), "\(tally.placeDays) place-days")
    }

    static func sweep(latitude: Double) -> Tally {
        var tally = Tally()
        for meridian in meridians {
            for date in dates {
                let label = "\(latitude)° \(meridian.longitude)° \(date.month ?? 0)/\(date.day ?? 0)"
                let days = zuhrPresets.map {
                    Calculator().day(
                        on: date, latitude: latitude, longitude: meridian.longitude, timeZone: meridian.zone, method: $0
                    )
                }
                let request = Calculator.Request(
                    date: date, latitude: latitude, longitude: meridian.longitude, timeZone: meridian.zone,
                    method: .isna
                )
                judgeDay(label, days: days, request: request, into: &tally)
            }
        }
        return tally
    }

    /// Judges one place-day's ʿAsr; `request` is the day's, for the solver `day(on:)` uses (`Calculator.asrSolver`).
    static func judgeDay(
        _ label: String, days: [Calculator.Day?], request: Calculator.Request?, into tally: inout Tally
    ) {
        let found = days.compactMap { $0 }
        // After Zuhr, Hanafi ʿAsr after ʿAsr, and before Maghrib.
        for day in found where !(day.zuhr < day.asr && day.asr < day.asrHanafi && day.asrHanafi < day.maghrib) {
            tally.problems.append("\(label): ʿAsr not between Zuhr and Maghrib")
        }
        // ʿAsr does not depend on the method.
        if Set(found.map(\.asr)).count > 1 || Set(found.map(\.asrHanafi)).count > 1 {
            tally.problems.append("\(label): ʿAsr differs by method")
        }
        guard let day = found.first, let request else { return }
        let (latitude, longitude) = (request.latitude, request.longitude)
        tally.placeDays += 1
        let noon = SolarOracle.noon(near: day.zuhr, latitude: latitude, longitude: longitude)
        let solver = Calculator.asrSolver(request)
        for factor in AsrSolver.ShadowFactor.allCases.map(\.rawValue) {
            guard let judge = SolarOracle.asr(
                factor: Double(factor), noon: noon, latitude: latitude, longitude: longitude
            ) else {
                tally.problems.append("\(label) factor \(factor): the judge found no ʿAsr")
                continue
            }
            tally.judged += 1
            // The solver's own instant: the judge's to within the two suns' difference, and shown rounded as Adhan
            // rounds.
            guard let exact = AsrSolver.ShadowFactor(rawValue: factor).flatMap({
                solver?.asr($0, before: day.maghrib)
            }) else {
                tally.problems.append("\(label) factor \(factor): the solver found no ʿAsr")
                continue
            }
            if abs(exact.timeIntervalSince(judge)) > judgeSlack {
                tally.problems.append("\(label) factor \(factor): unrounded, \(exact.timeIntervalSince(judge)) s")
            }
            if shown(day, factor: factor) != Calculator.roundedAsAdhan(exact) {
                tally.problems.append("\(label) factor \(factor): not the solver's instant rounded as Adhan rounds")
            }
            let gap = shown(day, factor: factor).timeIntervalSince(judge)
            if gap < -30 - judgeSlack { tally.problems.append("\(label) factor \(factor): \(gap) s early") }
            if gap > 60 { tally.problems.append("\(label) factor \(factor): \(gap) s late") }
        }
    }
}

// MARK: No collateral change

extension AdhanAsrTests {
    /// FNV-1a, 64 bits, over whole numbers: a fingerprint of a sweep's times.
    struct Fingerprint: Equatable, CustomStringConvertible {
        var value: UInt64 = 0xcbf2_9ce4_8422_2325
        var description: String { "0x" + String(value, radix: 16) }

        mutating func add(_ number: Int64) {
            withUnsafeBytes(of: number.littleEndian) { bytes in
                for byte in bytes {
                    value ^= UInt64(byte)
                    value = value &* 0x0000_0100_0000_01b3
                }
            }
        }

        mutating func add(_ instant: Date) {
            add(Int64(instant.timeIntervalSince1970))
        }
    }

    /// What the sweep gives for everything but ʿAsr, for one method: how many days have times, how many carry the
    /// note, and the fingerprint of every day's existence, Fajr, sunrise, Zuhr, Maghrib, ʿIshaʾ and note, in order.
    struct Unchanged: Equatable, CustomStringConvertible {
        var days = 0
        var noted = 0
        var fingerprint = Fingerprint()
        var description: String { "(days: \(days), noted: \(noted), fingerprint: \(fingerprint))" }
    }

    /// Recorded from the calculator as it stood before ʿAsr was solved against the sun (commit 4b6d929, 7 Dec 2026),
    /// by running `unchanged` on it; never edited to make the test pass. Since 8 Dec 2026 the sun check on sunrise and
    /// Maghrib (`AdhanHorizonTests`) refuses 54 of each method's place-days here, all noted and all at 66°N (9 to 12
    /// June, 1 to 6 July) and 66°S (9 to 13 December, 31 December to 3 January), and changes no time on any other day
    /// (compared day by day with 975cbdb), so these are 4b6d929's values less those days. 4b6d929's own: 81,940 days
    /// for each method; noted 8,483, 7,684, 8,426, 8,601 and 8,918; fingerprints 0x3c52b395a83a3a90,
    /// 0xd51bb5c532fc2763, 0xa5a8e0b18189ff35, 0xca7372ad351df7cb and 0x1c10224cfa9f9c53, in the order below.
    static let beforeTheChange: [Calculator.Method: Unchanged] = [
        .karachi: Unchanged(days: 81_886, noted: 8_429, fingerprint: Fingerprint(value: 0x1818_f437_9ad8_2e71)),
        .isna: Unchanged(days: 81_886, noted: 7_630, fingerprint: Fingerprint(value: 0x9fb9_53fa_6f4e_fa89)),
        .muslimWorldLeague: Unchanged(
            days: 81_886, noted: 8_372, fingerprint: Fingerprint(value: 0x33ca_7558_fcc0_6ef8)
        ),
        .ummAlQura: Unchanged(days: 81_886, noted: 8_547, fingerprint: Fingerprint(value: 0x17e0_eae5_4576_6715)),
        .egyptian: Unchanged(days: 81_886, noted: 8_864, fingerprint: Fingerprint(value: 0x56f3_aec3_5178_da25)),
    ]

    /// One method over the whole sweep: what is unchanged, and the days whose seven times are not in order, labelled
    /// with the first pair out of order.
    static func unchanged(_ method: Calculator.Method) -> (unchanged: Unchanged, outOfOrder: [String]) {
        var result = Unchanged()
        var outOfOrder: [String] = []
        let names = ["Fajr", "sunrise", "Zuhr", "ʿAsr", "Hanafi ʿAsr", "Maghrib", "ʿIshaʾ"]
        for latitude in sweepLatitudes {
            for meridian in meridians {
                for date in dates {
                    guard let day = Calculator().day(
                        on: date, latitude: latitude, longitude: meridian.longitude, timeZone: meridian.zone,
                        method: method
                    ) else {
                        result.fingerprint.add(0)
                        continue
                    }
                    let order = [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi, day.maghrib, day.isha]
                    if let first = order.indices.dropLast().first(where: { order[$0] >= order[$0 + 1] }) {
                        let label = "\(latitude)° \(meridian.longitude)° \(date.month ?? 0)/\(date.day ?? 0)"
                        outOfOrder.append("\(label): \(names[first + 1]) not after \(names[first])")
                    }
                    result.days += 1
                    result.fingerprint.add(1)
                    for instant in [day.fajr, day.sunrise, day.zuhr, day.maghrib, day.isha] {
                        result.fingerprint.add(instant)
                    }
                    guard let note = day.highLatitude else {
                        result.fingerprint.add(0)
                        continue
                    }
                    result.noted += 1
                    let rule: Int64 = note.rule == .twilightAngle ? 1 : 2
                    result.fingerprint.add(rule * 10 + (note.fajr ? 2 : 0) + (note.isha ? 4 : 0))
                }
            }
        }
        return (result, outOfOrder)
    }

    /// Before ʿAsr was solved against the sun, 831 days of this sweep, counted once per method, were out of order, all
    /// at 66° north and south: 466 with ʿAsr at or before Zuhr and 365 with Hanafi ʿAsr not after ʿAsr (H-36, 7 Dec
    /// 2026). The domain refuses a day out of order, so those dates showed no times.
    @Test("Every day of the sweep, by method: in order, with the Fajr, sunrise, Zuhr, Maghrib, ʿIshaʾ and note it had",
          arguments: Calculator.Method.allCases)
    func everyDayInOrderAndUnchanged(method: Calculator.Method) {
        let (now, outOfOrder) = Self.unchanged(method)
        #expect(now == Self.beforeTheChange[method], "\(method): \(now)")
        #expect(outOfOrder.isEmpty, "\(method): \(outOfOrder.count) days out of order: \(outOfOrder.prefix(5))")
    }
}
