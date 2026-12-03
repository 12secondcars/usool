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
        /// Set when Adhan's high-latitude rule, not the sun's angle, gave Fajr or ʿIshaʾ.
        public let highLatitude: HighLatitude?
    }

    /// Which high-latitude rule set Fajr or ʿIshaʾ (PR-8).
    public struct HighLatitude: Hashable, Sendable {
        public let rule: AdhanHighLatitudeRule
        public let fajr: Bool
        public let isha: Bool
    }

    public init() {}

    /// Times for the civil date in `date` (Gregorian year, month and day) on the place's own clock, `timeZone`
    /// (PR-9): Fajr to ʿAsr fall on that date there, and Maghrib and ʿIshaʾ on it or, at high latitudes in
    /// summer, just after its midnight.
    ///
    /// The high-latitude rule is `highLatitudeRule(latitude:)`: a seventh of the night beyond 48° north or south,
    /// the middle of the night nearer the equator. Nil when `date` lacks a year, month or day, or when the sun
    /// does not rise and set that day and rise again the next morning (around polar day and polar night):
    /// nothing is invented.
    public func day(
        on date: DateComponents, latitude: Double, longitude: Double, timeZone: TimeZone, method: Method
    ) -> Day? {
        guard let adhanDate = Self.solarDay(for: date, longitude: longitude, in: timeZone) else { return nil }
        let coordinates = Coordinates(latitude: latitude, longitude: longitude)
        var standard = method.adhanParameters
        standard.highLatitudeRule = Self.highLatitudeRule(latitude: latitude)
        var hanafi = standard
        hanafi.madhab = .hanafi
        guard let times = PrayerTimes(coordinates: coordinates, date: adhanDate, calculationParameters: standard),
              let hanafiTimes = PrayerTimes(coordinates: coordinates, date: adhanDate, calculationParameters: hanafi)
        else { return nil }
        return Day(
            fajr: times.fajr, sunrise: times.sunrise, zuhr: times.dhuhr, asr: times.asr, asrHanafi: hanafiTimes.asr,
            maghrib: times.maghrib, isha: times.isha,
            highLatitude: Self.highLatitude(at: coordinates, on: adhanDate, parameters: standard)
        )
    }

    /// Adhan's recommended high-latitude rule, read by distance from the equator: a seventh of the night beyond
    /// 48° north or south, the middle of the night nearer. Adhan's own `recommended(for:)` tests `latitude > 48`,
    /// so on its own the far south gets the middle of the night, and while nights lengthen each ʿIshaʾ lands at
    /// or after the next Fajr (Punta Arenas, 53°S, January). This is the conservative default under H-04 until
    /// Josh decides the rule (PRD §11 Q4).
    static func highLatitudeRule(latitude: Double) -> HighLatitudeRule {
        .recommended(for: Coordinates(latitude: abs(latitude), longitude: 0))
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

    /// Whether the high-latitude rule set Fajr or ʿIshaʾ. Adhan does not say, so this asks it twice, to the
    /// second: once as configured, and once with Fajr and ʿIshaʾ angles of 90°, which the sun never reaches, so
    /// Adhan returns the rule's own bound. Where the two agree, the rule gave the time. This holds because the
    /// rule in use is Adhan's recommended one (middle or seventh of the night), whose bound does not depend on
    /// the angle. ʿIshaʾ set as an interval after Maghrib (Umm al-Qura) is never the rule's.
    static func highLatitude(
        at coordinates: Coordinates, on adhanDate: DateComponents, parameters: CalculationParameters
    ) -> HighLatitude? {
        var exact = parameters
        exact.rounding = .none
        var bound = exact
        bound.fajrAngle = 90
        bound.ishaAngle = 90
        guard let actual = PrayerTimes(coordinates: coordinates, date: adhanDate, calculationParameters: exact),
              let rule = PrayerTimes(coordinates: coordinates, date: adhanDate, calculationParameters: bound)
        else { return nil }
        let fajr = abs(actual.fajr.timeIntervalSince(rule.fajr)) < 1
        let isha = parameters.ishaInterval == 0 && abs(actual.isha.timeIntervalSince(rule.isha)) < 1
        guard fajr || isha else { return nil }
        let used = parameters.highLatitudeRule ?? .recommended(for: coordinates)
        return HighLatitude(rule: AdhanHighLatitudeRule(used), fajr: fajr, isha: isha)
    }
}

/// Adhan's high-latitude rules, by the same names as `UsoolDomain.HighLatitudeRule`.
public enum AdhanHighLatitudeRule: String, Sendable {
    case middleOfTheNight, seventhOfTheNight, twilightAngle

    init(_ rule: HighLatitudeRule) {
        switch rule {
        case .middleOfTheNight: self = .middleOfTheNight
        case .seventhOfTheNight: self = .seventhOfTheNight
        case .twilightAngle: self = .twilightAngle
        }
    }
}

extension AdhanPrayerCalculator.Method {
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
