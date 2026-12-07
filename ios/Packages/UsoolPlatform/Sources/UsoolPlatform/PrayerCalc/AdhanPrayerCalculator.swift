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
    /// here is given it (`Method.parameters(asr:)`) and the note names it, both from here, so they cannot differ.
    static let rule = AdhanHighLatitudeRule.twilightAngle

    public init() {}

    /// Times for the civil date in `date` (Gregorian year, month and day) on the place's own clock, `timeZone`
    /// (PR-9): Fajr to ʿAsr fall on that date there, and Maghrib and ʿIshaʾ on it or, at high latitudes in
    /// summer, just after its midnight.
    ///
    /// At every latitude the high-latitude rule is Adhan's twilight angle (H-36 (b), Josh, 7 Dec 2026): Fajr no
    /// earlier than sunrise less angle/60 of the night, and ʿIshaʾ no later than Maghrib plus angle/60 of it, the
    /// night being Maghrib to the next sunrise (a quarter of it for ISNA's 15°). Nil when `date` lacks a year,
    /// month or day, or when the sun does not rise and set that day and rise again the next morning (around polar
    /// day and polar night): nothing is invented.
    public func day(
        on date: DateComponents, latitude: Double, longitude: Double, timeZone: TimeZone, method: Method
    ) -> Day? {
        guard let request = Request(
                  date: date, latitude: latitude, longitude: longitude, timeZone: timeZone, method: method
              ),
              let standard = Self.adhanRun(request, asr: .standard),
              let hanafi = Self.adhanRun(request, asr: .hanafi)
        else { return nil }
        return Day(
            fajr: standard.fajr, sunrise: standard.sunrise, zuhr: standard.zuhr, asr: standard.asr,
            asrHanafi: hanafi.asr, maghrib: standard.maghrib, isha: standard.isha, highLatitude: standard.highLatitude
        )
    }

    /// How a run of Adhan reckons ʿAsr, as `UsoolDomain.AsrMethod` does: one shadow length (standard) or two
    /// (Hanafi). Nothing else in a run depends on it.
    enum AsrMethod: CaseIterable, Sendable {
        case standard, hanafi
    }

    /// What `day(on:)` hands Adhan: the place, the date Adhan reads for the civil date (`solarDay`), and the method.
    struct Request {
        let coordinates: Coordinates
        let adhanDate: DateComponents
        let method: Method

        /// Nil when `date` lacks a year, month or day.
        init?(date: DateComponents, latitude: Double, longitude: Double, timeZone: TimeZone, method: Method) {
            guard let adhanDate = AdhanPrayerCalculator.solarDay(for: date, longitude: longitude, in: timeZone)
            else { return nil }
            coordinates = Coordinates(latitude: latitude, longitude: longitude)
            self.adhanDate = adhanDate
            self.method = method
        }
    }

    /// One run of Adhan for a day with the device's parameters: its times, each rounded to the minute, and which of
    /// Fajr and ʿIshaʾ the rule set.
    struct Run: Hashable, Sendable {
        let fajr: Date
        let sunrise: Date
        let zuhr: Date
        let asr: Date
        let maghrib: Date
        let isha: Date
        let highLatitude: HighLatitude?
    }

    /// Adhan's own answer for `request`, with ʿAsr reckoned by `asr`. Nil when the sun does not rise and set that
    /// day and rise again the next morning.
    static func adhanRun(_ request: Request, asr: AsrMethod) -> Run? {
        guard let times = PrayerTimes(
            coordinates: request.coordinates, date: request.adhanDate,
            calculationParameters: request.method.parameters(asr: asr)
        ) else { return nil }
        return Run(
            fajr: times.fajr, sunrise: times.sunrise, zuhr: times.dhuhr, asr: times.asr, maghrib: times.maghrib,
            isha: times.isha, highLatitude: highLatitude(request, asr: asr)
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

    /// Whether the device's rule (`rule`) set Fajr or ʿIshaʾ in Adhan's run for `request` with ʿAsr by `asr`. It
    /// builds that run's parameters itself and names the rule they use, so the note cannot name another rule.
    /// Adhan does not say, so this asks it twice, to the second: once as configured, and once with the rule
    /// loosened to the middle of the night. Adhan gives the later of the sun's Fajr and the rule's bound (for
    /// ʿIshaʾ, the earlier). The twilight-angle bound is angle/60 of the night from sunrise or Maghrib, under half
    /// the night for every method's angle (15° to 19.5°), so the middle of the night bounds less. Where the sun's
    /// angle gave the time, it is inside both bounds and the two answers agree; where the rule gave it, the looser
    /// bound moves it. A run with angles of 90°, which the sun never reaches, cannot find this rule's bound: the
    /// bound grows with the angle. ʿIshaʾ set as an interval after Maghrib (Umm al-Qura) is never the rule's.
    static func highLatitude(_ request: Request, asr: AsrMethod) -> HighLatitude? {
        var exact = request.method.parameters(asr: asr)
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
}

extension AdhanPrayerCalculator.Method {
    /// Adhan's preset for this method with the device's high-latitude rule (`AdhanPrayerCalculator.rule`) and
    /// ʿAsr reckoned by `asr`.
    func parameters(asr: AdhanPrayerCalculator.AsrMethod) -> CalculationParameters {
        var parameters = adhanParameters
        parameters.highLatitudeRule = AdhanPrayerCalculator.rule.adhan
        parameters.madhab = asr == .hanafi ? .hanafi : .shafi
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
