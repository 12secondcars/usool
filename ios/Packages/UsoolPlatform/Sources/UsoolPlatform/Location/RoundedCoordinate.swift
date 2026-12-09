import Foundation

/// A position rounded to 2 decimal places (about 1.1 km north to south), the only form in which the location
/// service hands a position on (CLAUDE.md rule 2, ARCHITECTURE §5.1, G1-15).
///
/// The only initialiser rounds, so nothing built from this type can carry more precision. The rounding is the
/// one `UsoolDomain.PrayerPlace.rounded` uses (half away from zero on the value times 100, never −0), so
/// `PrayerPlace(latitude:longitude:)` built from these values rounds to itself and gives the same `areaKey`.
///
/// Deliberately not `CustomStringConvertible`: coordinates are never logged (privacy.md §1.2).
public struct RoundedCoordinate: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    /// Nil for anything that is not a position on the Earth: non-finite values, latitudes outside [−90, 90]
    /// and longitudes outside [−180, 180] (Core Location's own valid range).
    public init?(latitude: Double, longitude: Double) {
        guard latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        self.latitude = Self.twoPlaces(latitude)
        self.longitude = Self.twoPlaces(longitude)
    }

    /// `"43.65,-79.38"`: the `PrayerTimesCache.areaKey` text, the same as `UsoolDomain.PrayerPlace.areaKey`
    /// (the backlog's `roundedAreaKey`). `String(format:)` takes no locale, so the separator is always ".".
    public var areaKey: String {
        String(format: "%.2f,%.2f", latitude, longitude)
    }

    private static func twoPlaces(_ value: Double) -> Double {
        let rounded = (value * 100).rounded() / 100
        return rounded == 0 ? 0 : rounded // never "-0.00"
    }
}
