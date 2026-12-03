import Foundation

/// Where the prayers are calculated. Full precision stays on the device (CLAUDE.md rule 2).
public struct PrayerPlace: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

/// The islamicapi.com calculation methods the app offers. Raw values are the API's `method` numbers and
/// `Profile.calcMethod`.
public enum PrayerCalculationMethod: Int, CaseIterable, Sendable {
    case karachi = 1
    case isna = 2
    case muslimWorldLeague = 3
    case ummAlQura = 4
    case egyptian = 5
}

/// Everything a day of times depends on apart from the date: the place, the method and the place's time zone
/// (carried by `calendar`, which is read as Gregorian).
public struct PrayerContext: Hashable, Sendable {
    public let place: PrayerPlace
    public let method: PrayerCalculationMethod
    public let calendar: Calendar

    public init(place: PrayerPlace, method: PrayerCalculationMethod, calendar: Calendar) {
        self.place = place
        self.method = method
        self.calendar = calendar
    }
}
