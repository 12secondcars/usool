import Foundation

/// Where the prayers are calculated. Full precision stays on the device (CLAUDE.md rule 2).
public struct PrayerPlace: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    /// The place rounded to 2 decimal places (about 1 km): the only form that may leave the phone.
    public var rounded: PrayerPlace {
        PrayerPlace(latitude: Self.twoPlaces(latitude), longitude: Self.twoPlaces(longitude))
    }

    /// `"43.65,-79.38"`: `PrayerTimesCache.areaKey`.
    public var areaKey: String {
        String(format: "%.2f,%.2f", rounded.latitude, rounded.longitude)
    }

    private static func twoPlaces(_ value: Double) -> Double {
        let rounded = (value * 100).rounded() / 100
        return rounded == 0 ? 0 : rounded // never "-0.00"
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

    /// Whether times made for `previous` are no longer right here, so the schedule must be built again and the
    /// reminder plan made again (PRD §7.2, PR-7). True when the 2 dp area, the method or the time zone changed.
    /// GPS jitter inside one area, or a calendar setting other than the zone, is not a change (no churn, NT-3).
    public func requiresRebuild(from previous: PrayerContext?) -> Bool {
        guard let previous else { return true }
        return previous.place.areaKey != place.areaKey
            || previous.method != method
            || previous.calendar.timeZone.identifier != calendar.timeZone.identifier
    }
}
