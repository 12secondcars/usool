import Foundation

/// ʿAsr by the shadow rule, solved for the instant against the sun itself (`SunAltitude`), for
/// `AdhanPrayerCalculator`. The rule is the device's, unchanged: ʿAsr begins when an object's shadow equals its length
/// times the shadow factor plus its noon shadow (factor 1, and 2 by the Hanafi reckoning). Only the arithmetic is this
/// type's. Adhan works the rule out in one step from the sun's declination at 0h UTC (`SolarTime.afternoon`), which at
/// higher latitudes puts ʿAsr minutes early or late (in the north, early from October to December and late from
/// January to March), and at 66° can put it before Zuhr (H-36, measured 7 Dec 2026).
///
/// - The noon altitude is the sun's altitude at the day's solar noon at the place: the highest `SunAltitude` gives
///   (its geometric centre, no refraction) within `noonWindow` of the day's Zuhr, found by golden-section search.
/// - The target altitude is arccot(n + cot(noon altitude)), n the shadow factor: the altitude at which an object of
///   length 1 casts a shadow n + cot(noon altitude) long.
/// - ʿAsr is the instant after solar noon and before sunset at which the sun's altitude equals the target, found by
///   bisection to `precision`.
///
/// Pure: the same place and instants give the same answer. Nil, never a guess, when there is nothing to solve.
struct AsrSolver: Sendable {
    /// How many lengths of an object its ʿAsr shadow adds to its noon shadow: one, or two by the Hanafi reckoning.
    enum ShadowFactor: Int, CaseIterable, Sendable {
        case one = 1
        case two = 2
    }

    /// How far from the day's Zuhr the sun's highest point is looked for. Adhan's Zuhr is its transit plus the
    /// preset's minute (none for Umm al-Qura), rounded to the minute, so the transit is within 90 s of it.
    static let noonWindow: TimeInterval = 10 * 60

    /// How close the bisection brings ʿAsr to the instant the sun reaches the target, in seconds.
    static let precision: TimeInterval = 0.001

    let latitude: Double
    let longitude: Double
    /// The day's solar noon: the instant of the sun's highest altitude near the day's Zuhr.
    let noon: Date
    /// The sun's altitude at `noon`, in degrees.
    let noonAltitude: Double

    /// The solver for the day whose Zuhr is `zuhr`, at a place (longitude east): finds that day's solar noon.
    init(noonNear zuhr: Date, latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
        let ratio = (5.0.squareRoot() - 1) / 2
        var (low, high) = (zuhr.addingTimeInterval(-Self.noonWindow), zuhr.addingTimeInterval(Self.noonWindow))
        var left = Self.instant(between: high, low, at: ratio)
        var right = Self.instant(between: low, high, at: ratio)
        var (leftAltitude, rightAltitude) = (Self.altitude(left, latitude, longitude),
                                             Self.altitude(right, latitude, longitude))
        while high.timeIntervalSince(low) > Self.precision {
            if leftAltitude > rightAltitude {
                (high, right, rightAltitude) = (right, left, leftAltitude)
                left = Self.instant(between: high, low, at: ratio)
                leftAltitude = Self.altitude(left, latitude, longitude)
            } else {
                (low, left, leftAltitude) = (left, right, rightAltitude)
                right = Self.instant(between: low, high, at: ratio)
                rightAltitude = Self.altitude(right, latitude, longitude)
            }
        }
        noon = Self.instant(between: low, high, at: 0.5)
        noonAltitude = Self.altitude(noon, latitude, longitude)
    }

    /// The altitude in degrees at which an object's shadow is `factor` lengths longer than its noon shadow, when the
    /// sun's noon altitude is `noonAltitude` degrees: arccot(n + cot(noon altitude)). Nil when the sun's centre is not
    /// above the horizon at noon, so there is no noon shadow to add to.
    static func targetAltitude(noonAltitude: Double, factor: ShadowFactor) -> Double? {
        guard noonAltitude > 0 else { return nil }
        let radians = Double.pi / 180
        let shadow = Double(factor.rawValue) + 1 / tan(noonAltitude * radians)
        return atan(1 / shadow) / radians
    }

    /// The unrounded instant after `noon` and before `sunset` at which the sun reaches the target altitude for
    /// `factor`. Nil when there is no noon shadow (`targetAltitude`) or the sun is not below the target by `sunset`,
    /// so the crossing is not in between.
    func asr(_ factor: ShadowFactor, before sunset: Date) -> Date? {
        guard let target = Self.targetAltitude(noonAltitude: noonAltitude, factor: factor),
              sunset > noon, altitude(sunset) < target
        else { return nil }
        // The sun is above the target at noon and below it at sunset, and goes down all the way between.
        var (above, below) = (noon, sunset)
        while below.timeIntervalSince(above) > Self.precision {
            let middle = Self.instant(between: above, below, at: 0.5)
            if altitude(middle) > target { above = middle } else { below = middle }
        }
        return Self.instant(between: above, below, at: 0.5)
    }

    private func altitude(_ instant: Date) -> Double {
        Self.altitude(instant, latitude, longitude)
    }

    private static func altitude(_ instant: Date, _ latitude: Double, _ longitude: Double) -> Double {
        SunAltitude.degrees(at: instant, latitude: latitude, longitude: longitude)
    }

    /// The instant `fraction` of the way from `start` to `end`.
    private static func instant(between start: Date, _ end: Date, at fraction: Double) -> Date {
        start.addingTimeInterval(end.timeIntervalSince(start) * fraction)
    }
}
