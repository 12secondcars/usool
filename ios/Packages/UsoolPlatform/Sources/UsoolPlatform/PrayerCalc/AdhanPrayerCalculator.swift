internal import Adhan
import Foundation

/// Adhan Swift (vendored, ADR 004) behind a Foundation-only surface: nothing outside this package sees Adhan.
///
/// `UsoolPlatform` cannot depend on `UsoolDomain` (ST-5), so `UsoolFeatures` adapts this to the domain's
/// `DeviceCalculator`: `Method(rawValue: method.rawValue)` in, a field-for-field copy of `Day` out.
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
    }

    public init() {}

    /// Times for the civil date in `date` (Gregorian year, month and day) at a place.
    ///
    /// Adhan applies its recommended high-latitude rule when none is set: a seventh of the night above 48°,
    /// the middle of the night below (H-04's conservative default). Nil when `date` lacks a year, month or day,
    /// or when the sun does not both rise and set that day (polar day or night).
    public func day(on date: DateComponents, latitude: Double, longitude: Double, method: Method) -> Day? {
        guard let year = date.year, let month = date.month, let dayOfMonth = date.day else { return nil }
        let civil = DateComponents(year: year, month: month, day: dayOfMonth)
        let coordinates = Coordinates(latitude: latitude, longitude: longitude)
        let standard = method.adhanParameters
        var hanafi = standard
        hanafi.madhab = .hanafi
        guard let times = PrayerTimes(coordinates: coordinates, date: civil, calculationParameters: standard),
              let hanafiTimes = PrayerTimes(coordinates: coordinates, date: civil, calculationParameters: hanafi)
        else { return nil }
        return Day(
            fajr: times.fajr, sunrise: times.sunrise, zuhr: times.dhuhr, asr: times.asr, asrHanafi: hanafiTimes.asr,
            maghrib: times.maghrib, isha: times.isha
        )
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
