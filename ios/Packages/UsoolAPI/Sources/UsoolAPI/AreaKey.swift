import Foundation

/// A place, rounded to 2 decimal places (about a kilometre).
///
/// This is the only way to give `UsoolAPIClient` a location, so an unrounded coordinate cannot
/// reach the network: the rounding happens in the initialiser and the stored values are `let`.
/// Precise location never leaves the device (CLAUDE.md rule 2).
public struct AreaKey: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    /// Rounds both values to 2 decimal places, halves away from zero.
    public init(latitude: Double, longitude: Double) {
        self.latitude = Self.round2(latitude)
        self.longitude = Self.round2(longitude)
    }

    private static func round2(_ value: Double) -> Double {
        (value * 100).rounded(.toNearestOrAwayFromZero) / 100
    }
}
