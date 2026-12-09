internal import Adhan
import Foundation

/// Adhan Swift (vendored, ADR 004) behind a Foundation-only surface: nothing outside this package sees Adhan.
///
/// `UsoolPlatform` cannot depend on `UsoolDomain` (ST-5), so `UsoolFeatures` adapts this to the domain's
/// `DeviceCalculator`: the date's year, month and day, the place, the zone it was given and
/// `Method(rawValue: method.rawValue)` in, a field-for-field copy of `Day` out.
public struct AdhanPrayerCalculator: Sendable {
    /// islamicapi.com's method numbers (`Profile.calcMethod`), each mapped to Adhan's preset of the same name.
    public enum Method: Int, CaseIterable, Sendable {
        case karachi = 1
        case isna = 2
        case muslimWorldLeague = 3
        case ummAlQura = 4
        case egyptian = 5
    }

    /// One day of times, as instants, each rounded to the nearest minute (Adhan's default).
    public struct Day: Hashable, Sendable {
        public let fajr: Date
        public let sunrise: Date
        public let zuhr: Date
        public let asr: Date
        public let asrHanafi: Date
        public let maghrib: Date
        public let isha: Date
        /// Set when the high-latitude rule, not the sun's angle, gave Fajr or ʿIshaʾ.
        public let highLatitude: HighLatitude?
    }

    /// Which high-latitude rule set Fajr or ʿIshaʾ (PR-8): on the device, always the twilight angle.
    public struct HighLatitude: Hashable, Sendable {
        public let rule: AdhanHighLatitudeRule
        public let fajr: Bool
        public let isha: Bool
    }

    /// The device's one high-latitude rule, H-36 (b) (Josh, 7 Dec 2026: "Yes, twilight angle"). Every run of Adhan
    /// here is given it (`Method.parameters`) and the note names it, both from here, so they cannot differ.
    static let rule = AdhanHighLatitudeRule.twilightAngle

    public init() {}

    /// Times for the civil date in `date` (Gregorian year, month and day) on the place's own clock, `timeZone`
    /// (PR-9): Fajr to ʿAsr fall on that date there, and Maghrib and ʿIshaʾ on it or, at high latitudes in
    /// summer, just after its midnight.
    ///
    /// Adhan's sunrise and Maghrib, and the next sunrise its night runs to, are checked against the sun first: a day
    /// where one of them is not where the sun crosses the horizon is refused (`risesAndSetsWithTheSun`), because
    /// every other time but Zuhr is worked out from them.
    ///
    /// At every latitude the high-latitude rule is Adhan's twilight angle (H-36 (b), Josh, 7 Dec 2026): Fajr no
    /// earlier than sunrise less angle/60 of the night, and ʿIshaʾ no later than Maghrib plus angle/60 of it, the
    /// night being Maghrib to the next sunrise (a quarter of it for ISNA's 15°). Each Fajr and ʿIshaʾ that Adhan
    /// works out from the method's angle is checked against the sun, and where the sun has not reached the angle the
    /// day shows the rule's limit instead, noted (`guarded`).
    ///
    /// ʿAsr and Hanafi ʿAsr are not Adhan's: `AsrSolver` solves the shadow rule for the instant against the sun, with
    /// shadow factor 1 and 2, after the day's solar noon and before its Maghrib, and each is rounded as Adhan rounds
    /// its other times (`roundedAsAdhan`). Adhan's presets for the five methods add no minutes to ʿAsr.
    ///
    /// Nil when `date` lacks a year, month or day, when the sun does not rise and set that day and rise again the
    /// next morning (around polar day and polar night), when Adhan's sunrise, Maghrib or next sunrise is not the
    /// sun's (`risesAndSetsWithTheSun`, near the days polar day begins and ends), when a time the sun has not reached
    /// cannot be replaced because Adhan has no times for the next day (`guarded`), or when the sun's centre is not
    /// above the horizon at noon, so there is no noon shadow for ʿAsr (beyond about 66.5°, around midwinter):
    /// nothing is invented.
    public func day(
        on date: DateComponents, latitude: Double, longitude: Double, timeZone: TimeZone, method: Method
    ) -> Day? {
        guard let request = Request(
                  date: date, latitude: latitude, longitude: longitude, timeZone: timeZone, method: method
              ),
              let adhan = Self.adhanRun(request), Self.risesAndSetsWithTheSun(adhan, request),
              let run = Self.guarded(adhan, request),
              let solver = AsrSolver(noonNear: run.zuhr, latitude: latitude, longitude: longitude),
              let asr = solver.asr(.one, before: run.maghrib),
              let asrHanafi = solver.asr(.two, before: run.maghrib)
        else { return nil }
        return Day(
            fajr: run.fajr, sunrise: run.sunrise, zuhr: run.zuhr, asr: Self.roundedAsAdhan(asr),
            asrHanafi: Self.roundedAsAdhan(asrHanafi), maghrib: run.maghrib, isha: run.isha,
            highLatitude: run.highLatitude
        )
    }

    /// What `day(on:)` hands Adhan: the place, the date Adhan reads for the civil date (`solarDay`), and the method.
    struct Request {
        let latitude: Double
        let longitude: Double
        let adhanDate: DateComponents
        let method: Method

        /// Nil when `date` lacks a year, month or day.
        init?(date: DateComponents, latitude: Double, longitude: Double, timeZone: TimeZone, method: Method) {
            guard let adhanDate = AdhanPrayerCalculator.solarDay(for: date, longitude: longitude, in: timeZone)
            else { return nil }
            self.latitude = latitude
            self.longitude = longitude
            self.adhanDate = adhanDate
            self.method = method
        }

        var coordinates: Coordinates { Coordinates(latitude: latitude, longitude: longitude) }

        /// The day after `adhanDate`, as Adhan counts it for the next sunrise: the next UTC day.
        var nextAdhanDate: DateComponents? {
            var utc = Calendar(identifier: .gregorian)
            guard let zone = TimeZone(secondsFromGMT: 0) else { return nil }
            utc.timeZone = zone
            guard let today = utc.date(from: adhanDate),
                  let next = utc.date(byAdding: .day, value: 1, to: today)
            else { return nil }
            return utc.dateComponents([.year, .month, .day], from: next)
        }
    }

    /// One run of Adhan for a day with the device's parameters: its times, each rounded to the minute, and which of
    /// Fajr and ʿIshaʾ the rule set. Adhan works out an ʿAsr too (one shadow length, its default); the device does
    /// not use it (`AsrSolver`).
    struct Run: Hashable, Sendable {
        let fajr: Date
        let sunrise: Date
        let zuhr: Date
        let maghrib: Date
        let isha: Date
        let highLatitude: HighLatitude?
    }

    /// Adhan's own answer for `request`. Nil when the sun does not rise and set that day and rise again the next
    /// morning.
    static func adhanRun(_ request: Request) -> Run? {
        guard let times = PrayerTimes(
            coordinates: request.coordinates, date: request.adhanDate,
            calculationParameters: request.method.parameters
        ) else { return nil }
        return Run(
            fajr: times.fajr, sunrise: times.sunrise, zuhr: times.dhuhr, maghrib: times.maghrib, isha: times.isha,
            highLatitude: highLatitude(request)
        )
    }

    /// The date to hand Adhan so that its day is `date` on the place's clock. Adhan reads its date as a UTC day
    /// and puts solar noon on it by longitude, so west of 180° on a clock 13 hours or more ahead of UTC (Apia,
    /// Nukuʻalofa, Kiritimati, the Chatham Islands) the same date is the next local day. The answer is the date
    /// that the place's local mean solar time shows when its civil clock reads noon on `date`: `date` itself
    /// almost everywhere, the day before there. Nil when `date` lacks a year, month or day.
    static func solarDay(for date: DateComponents, longitude: Double, in timeZone: TimeZone) -> DateComponents? {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        guard let year = date.year, let month = date.month, let day = date.day,
              let civilNoon = local.date(from: DateComponents(year: year, month: month, day: day, hour: 12)),
              let utcZone = TimeZone(secondsFromGMT: 0)
        else { return nil }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = utcZone
        return utc.dateComponents([.year, .month, .day], from: civilNoon.addingTimeInterval(longitude / 15 * 3_600))
    }

    // MARK: Sunrise and Maghrib against the sun

    /// Where the sun's centre is at Adhan's sunrise and sunset (its Maghrib), in degrees: 50′ below the horizon, for
    /// refraction and the sun's radius (Adhan's `SolarTime`).
    static let horizon = -50.0 / 60

    /// How far from `horizon`, in degrees, the sun's centre may be at a sunrise or Maghrib Adhan gives
    /// (`crossesTheHorizon`). Where Adhan is right, the sun there is within about 0.13° of it: the time is rounded to
    /// the minute, half a minute either way, and the sun moves at most 0.25° a minute (at the equator). Sweeps of
    /// 2026 to 2028 and 2045 (58° to 72° every day, the world every fourth day; 8 Dec 2026) found the sun within
    /// 0.129° of it wherever Adhan's time was within 90 s of the sun's (by NOAA's equations), but anywhere from 0.004°
    /// to 15° off it where Adhan's time was not: on a day the sun only just sets it moves so slowly that a Maghrib
    /// many minutes early has it only hundredths of a degree up. The altitude alone does not tell those from right
    /// times, so `crossingWindow` does.
    static let horizonMargin = 0.2

    /// How close to a sunrise or Maghrib Adhan gives, in seconds, the sun must cross `horizon`: the QA plan's ±2 min
    /// parity tolerance (QA §4.5). Adhan's own time (before rounding) was within 2.5 s of NOAA's at or below 60° in
    /// the sweeps, so this binds only on the days the sun only just sets.
    static let crossingWindow: TimeInterval = 120

    /// How far past `horizon`, in degrees, the sun must be `crossingWindow` either side of a sunrise or Maghrib: the
    /// most `SunAltitude` may differ from NOAA's equations (`SunAltitudeTests`; it was within 0.011° of PyEphem in
    /// 150,000 samples to 89°, doubt review of 7 Dec 2026). Any sun within this of the device's crosses inside the
    /// window too, so a time that passes is within `crossingWindow` of the sun's own, whichever of them is right.
    static let crossingSlack = 0.02

    /// Whether Adhan's sunrise and Maghrib in `run`, and the next sunrise its night runs to (`nextSunrise`), are where
    /// the sun crosses `horizon` (`crossesTheHorizon`). Adhan solves for the sun at `horizon` in one step from the
    /// sun's place at 0h UTC, and near the days polar day begins and ends, where the sun only just sets, that step can
    /// land hours from it: a Maghrib with the sun 11° up and four hours to go, a sunrise an hour late (doubt review,
    /// 8 Dec 2026). Fajr, ʿAsr's bound, Maghrib and ʿIshaʾ all come from these three, and the night they span sets
    /// Fajr and ʿIshaʾ wherever the twilight-angle rule does, so where one misses the day is refused, not repaired.
    /// False too when Adhan has no times for the next day, so the night's end cannot be checked.
    static func risesAndSetsWithTheSun(_ run: Run, _ request: Request) -> Bool {
        guard crossesTheHorizon(at: run.sunrise, rising: true, request),
              crossesTheHorizon(at: run.maghrib, rising: false, request),
              let next = nextSunrise(request), next > run.maghrib
        else { return false }
        return crossesTheHorizon(at: next, rising: true, request)
    }

    /// Whether the sun's centre (`SunAltitude`) is within `horizonMargin` of `horizon` at `instant` and crosses it,
    /// rising or setting, within `crossingWindow` of it: on the near side by at least `crossingSlack` that long
    /// before, and on the far side by at least as much that long after.
    static func crossesTheHorizon(at instant: Date, rising: Bool, _ request: Request) -> Bool {
        func beyond(_ offset: TimeInterval) -> Double {
            let altitude = SunAltitude.degrees(
                at: instant.addingTimeInterval(offset), latitude: request.latitude, longitude: request.longitude
            )
            return (altitude - horizon) * (rising ? 1 : -1)
        }
        return abs(beyond(0)) <= horizonMargin
            && beyond(-crossingWindow) <= -crossingSlack
            && beyond(crossingWindow) >= crossingSlack
    }

    /// The next sunrise Adhan measures `request`'s night to, to the second: the sunrise of its run for the next day
    /// (`nextAdhanDate`), as `limits` reads it. Nil when Adhan has no times for the next day.
    static func nextSunrise(_ request: Request) -> Date? {
        var exact = request.method.parameters
        exact.rounding = .none
        guard let next = request.nextAdhanDate else { return nil }
        return PrayerTimes(coordinates: request.coordinates, date: next, calculationParameters: exact)?.sunrise
    }

    // MARK: Fajr and ʿIshaʾ against the sun

    /// How far short of a method's angle, in degrees, the sun may be at a Fajr or ʿIshaʾ that Adhan worked out from
    /// that angle before `guarded` sets the time aside. The doubt review of 7 Dec 2026 chose it. Where Adhan's angle
    /// solution is right, the sun at its time is within about 0.15° of the angle: the time is rounded to the minute,
    /// half a minute either way, and the sun moves at most 0.25° a minute; `SunAltitude` is good to about 0.02°.
    /// Where the solution is wrong, the sun is degrees short. Scans from the equator to 66° north and south (five
    /// methods, 2026 to 2035 from 30°, 7 Dec 2026) found right solutions at most 0.13° short and wrong ones at least
    /// 2.8° short, so the margin neither sets aside a right time nor lets a wrong one through.
    static let angleMargin = 0.5

    /// The device's rule's limits for one day, rounded to the minute as Adhan rounds: Fajr no earlier, ʿIshaʾ no
    /// later. `isha` is nil where ʿIshaʾ is an interval after Maghrib (Umm al-Qura), which no rule bounds.
    struct Limits: Hashable, Sendable {
        let fajr: Date
        let isha: Date?
    }

    /// `run` with each Fajr and ʿIshaʾ that Adhan worked out from an angle checked against the sun itself
    /// (`SunAltitude`). Adhan solves for the angle in one step, and where the sun only just reaches it, that step can
    /// land well short of it: ʿIshaʾ hours early, while the sun has not got there, or Fajr long after it has
    /// (doubt review, 7 Dec 2026). Where the rule did not set the time and the sun there is more than `angleMargin`
    /// short of the angle, the time becomes the rule's limit (`limits`) and the note says the rule set it. A sun that
    /// only just reaches the angle does so near the middle of the night, after the ʿIshaʾ limit and before the Fajr
    /// limit, so the limit is the rule's answer for that night. Nothing else in the run changes.
    ///
    /// Nil, so the day is refused, when a time has missed and Adhan has no times for the next day to find the night
    /// from (the last day before the sun stops setting or rising): nothing is invented.
    static func guarded(_ run: Run, _ request: Request) -> Run? {
        let parameters = request.method.parameters
        func short(_ time: Date, of angle: Double) -> Bool {
            SunAltitude.degrees(at: time, latitude: request.latitude, longitude: request.longitude)
                > -angle + angleMargin
        }
        let ruleFajr = run.highLatitude?.fajr ?? false
        let ruleIsha = run.highLatitude?.isha ?? false
        let fajrMissed = !ruleFajr && short(run.fajr, of: parameters.fajrAngle)
        let ishaMissed = parameters.ishaInterval == 0 && !ruleIsha && short(run.isha, of: parameters.ishaAngle)
        guard fajrMissed || ishaMissed else { return run }
        guard let limits = limits(request) else { return nil }
        var isha = run.isha
        if ishaMissed {
            guard let limit = limits.isha else { return nil }
            isha = limit
        }
        return Run(
            fajr: fajrMissed ? limits.fajr : run.fajr, sunrise: run.sunrise, zuhr: run.zuhr, maghrib: run.maghrib,
            isha: isha,
            highLatitude: HighLatitude(rule: rule, fajr: ruleFajr || fajrMissed, isha: ruleIsha || ishaMissed)
        )
    }

    /// The device's rule's limits for `request`, worked out as Adhan's `PrayerTimes` works out its bounds: the night
    /// is Maghrib to the next sunrise (Adhan's own, to the second, from a run that does not round), Fajr is no earlier
    /// than sunrise less the rule's share of it and ʿIshaʾ no later than Maghrib plus that share (angle/60 for the
    /// twilight angle). Adhan's presets for the five methods add no minutes to Fajr, sunrise, Maghrib or ʿIshaʾ (only
    /// Zuhr's +1), so these are rounded as they stand. Where the rule set a time, Adhan's time is this limit to the
    /// second (`AdhanAngleGuardTests`). Nil when Adhan has no times for this day or the next.
    static func limits(_ request: Request) -> Limits? {
        var exact = request.method.parameters
        exact.rounding = .none
        guard let next = request.nextAdhanDate,
              let today = PrayerTimes(
                  coordinates: request.coordinates, date: request.adhanDate, calculationParameters: exact
              ),
              let tomorrow = PrayerTimes(coordinates: request.coordinates, date: next, calculationParameters: exact)
        else { return nil }
        let night = tomorrow.sunrise.timeIntervalSince(today.maghrib)
        let fajr = today.sunrise.addingTimeInterval(-(rule.portion(of: exact.fajrAngle) * night))
        let isha = exact.ishaInterval == 0
            ? today.maghrib.addingTimeInterval(rule.portion(of: exact.ishaAngle) * night) : nil
        return Limits(fajr: roundedAsAdhan(fajr), isha: isha.map(roundedAsAdhan))
    }

    /// `instant` rounded to the nearest minute the way Adhan rounds every time (`Rounding.nearest`): its UTC clock's
    /// whole seconds, then up from 30.
    static func roundedAsAdhan(_ instant: Date) -> Date {
        var utc = Calendar(identifier: .gregorian)
        guard let zone = TimeZone(secondsFromGMT: 0) else { return instant }
        utc.timeZone = zone
        var clock = utc.dateComponents([.year, .month, .day, .hour, .minute, .second], from: instant)
        clock.minute = (clock.minute ?? 0) + Int((Double(clock.second ?? 0) / 60).rounded())
        clock.second = 0
        return utc.date(from: clock) ?? instant
    }

    /// Whether the device's rule (`rule`) set Fajr or ʿIshaʾ in Adhan's run for `request`. It builds that run's
    /// parameters itself and names the rule they use, so the note cannot name another rule.
    /// Adhan does not say, so this asks it twice, to the second: once as configured, and once with the rule
    /// loosened to the middle of the night. Adhan gives the later of the sun's Fajr and the rule's bound (for
    /// ʿIshaʾ, the earlier). The twilight-angle bound is angle/60 of the night from sunrise or Maghrib, under half
    /// the night for every method's angle (15° to 19.5°), so the middle of the night bounds less. Where the sun's
    /// angle gave the time, it is inside both bounds and the two answers agree; where the rule gave it, the looser
    /// bound moves it. A run with angles of 90°, which the sun never reaches, cannot find this rule's bound: the
    /// bound grows with the angle. ʿIshaʾ set as an interval after Maghrib (Umm al-Qura) is never the rule's.
    static func highLatitude(_ request: Request) -> HighLatitude? {
        var exact = request.method.parameters
        exact.rounding = .none
        var looser = exact
        looser.highLatitudeRule = .middleOfTheNight
        let (coordinates, adhanDate) = (request.coordinates, request.adhanDate)
        guard let actual = PrayerTimes(coordinates: coordinates, date: adhanDate, calculationParameters: exact),
              let loose = PrayerTimes(coordinates: coordinates, date: adhanDate, calculationParameters: looser)
        else { return nil }
        let fajr = abs(actual.fajr.timeIntervalSince(loose.fajr)) >= 1
        let isha = exact.ishaInterval == 0 && abs(actual.isha.timeIntervalSince(loose.isha)) >= 1
        guard fajr || isha else { return nil }
        return HighLatitude(rule: rule, fajr: fajr, isha: isha)
    }
}

/// Adhan's high-latitude rules, by the same names as `UsoolDomain.HighLatitudeRule`. The device uses only
/// `twilightAngle` (H-36 (b)); the other two keep the names in step with the domain's.
public enum AdhanHighLatitudeRule: String, Sendable {
    case middleOfTheNight, seventhOfTheNight, twilightAngle

    /// Adhan's rule of the same name.
    var adhan: HighLatitudeRule {
        switch self {
        case .middleOfTheNight: .middleOfTheNight
        case .seventhOfTheNight: .seventhOfTheNight
        case .twilightAngle: .twilightAngle
        }
    }

    /// The share of the night the rule allows before sunrise for Fajr, or after Maghrib for ʿIshaʾ, for a method's
    /// angle in degrees, as Adhan's `CalculationParameters.nightPortions` gives it.
    func portion(of angle: Double) -> Double {
        switch self {
        case .middleOfTheNight: 1.0 / 2
        case .seventhOfTheNight: 1.0 / 7
        case .twilightAngle: angle / 60
        }
    }
}

extension AdhanPrayerCalculator.Method {
    /// Adhan's preset for this method with the device's high-latitude rule (`AdhanPrayerCalculator.rule`). Its ʿAsr
    /// setting is left as the preset has it; the device does not use Adhan's ʿAsr.
    var parameters: CalculationParameters {
        var parameters = adhanParameters
        parameters.highLatitudeRule = AdhanPrayerCalculator.rule.adhan
        return parameters
    }

    /// Adhan's own presets, unchanged (including their built-in minute adjustments, such as +1 min on Zuhr).
    var adhanParameters: CalculationParameters {
        switch self {
        case .karachi: CalculationMethod.karachi.params
        case .isna: CalculationMethod.northAmerica.params
        case .muslimWorldLeague: CalculationMethod.muslimWorldLeague.params
        case .ummAlQura: CalculationMethod.ummAlQura.params
        case .egyptian: CalculationMethod.egyptian.params
        }
    }
}
