import Foundation

/// A place, rounded to 2 decimal places (about a kilometre).
///
/// This is the only way to give `UsoolAPIClient` a location, so an unrounded coordinate cannot
/// reach the network: the rounding happens in the initialiser and the stored values are `let`.
/// Precise location never leaves the device (CLAUDE.md rule 2).
public struct AreaKey: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    /// Rounds both values to 2 decimal places, halves away from zero. A value that rounds to zero is `0.0`,
    /// never `-0.0`, so the 0.00 cell is one cell on the wire (as in `PrayerArea` and `RoundedCoordinate`).
    ///
    /// - Throws: `AreaKeyError.invalidCoordinate` when a value is not finite, or is outside ±90 latitude
    ///   or ±180 longitude. Nothing is sent for such a place.
    public init(latitude: Double, longitude: Double) throws(AreaKeyError) {
        guard latitude.isFinite, longitude.isFinite, abs(latitude) <= 90, abs(longitude) <= 180 else {
            throw .invalidCoordinate
        }
        self.latitude = Self.round2(latitude)
        self.longitude = Self.round2(longitude)
    }

    private static func round2(_ value: Double) -> Double {
        let rounded = (value * 100).rounded(.toNearestOrAwayFromZero) / 100
        return rounded == 0 ? 0 : rounded // never "-0.0"
    }
}

/// Why an `AreaKey` could not be made.
public enum AreaKeyError: Error, Sendable, Equatable {
    /// Not finite, or outside ±90 latitude or ±180 longitude.
    case invalidCoordinate
}
