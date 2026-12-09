import Foundation

/// ʿAsr by the shadow rule, solved for the instant against the sun itself (`SunAltitude`), for
/// `AdhanPrayerCalculator`. The rule is the device's, unchanged: ʿAsr begins when an object's shadow equals its length
/// times the shadow factor plus its noon shadow (factor 1, and 2 by the Hanafi reckoning). Only the arithmetic is this
/// type's. Adhan works the rule out in one step from the sun's declination at 0h UTC (`SolarTime.afternoon`), which at
/// higher latitudes puts ʿAsr minutes early or late (in the north, early from October to December and late from
/// January to March), and at 66° can put it before Zuhr (H-36, measured 7 Dec 2026).
///
/// - The noon altitude is the sun's altitude at the day's solar noon at the place: the highest `SunAltitude` gives
///   (its geometric centre, no refraction) within `noonWindow` of the day's mean solar noon, found by golden-section
///   search. Nothing a method sets moves that search, so every method gets the same ʿAsr.
/// - The target altitude is arccot(n + cot(noon altitude)), n the shadow factor: the altitude at which an object of
///   length 1 casts a shadow n + cot(noon altitude) long.
/// - ʿAsr is the instant after solar noon and before sunset at which the sun's altitude equals the target, found by
///   bisection to `precision`.
///
/// Pure: the same place and instants give the same answer. Nil, never a guess, when there is nothing to solve or a
/// search does not converge within `iterationCap` steps.
struct AsrSolver: Sendable {
    /// How many lengths of an object its ʿAsr shadow adds to its noon shadow: one, or two by the Hanafi reckoning.
    enum ShadowFactor: Int, CaseIterable, Sendable {
        case one = 1
        case two = 2
    }

    /// How far from the day's mean solar noon (`AdhanPrayerCalculator.Request.meanSolarNoon`) the sun's highest point
    /// is looked for. The equation of time keeps the sun's transit within about 16.5 min of mean solar noon, and from
    /// 66°S to 66°N over 2026 to 2028 and 2045 the highest point was 17.0 min before it to 14.7 min after it (8 Dec
    /// 2026). The search used to start from Zuhr, which the doubt review of 8 Dec 2026 found up to about 129 s from the
    /// sun's highest point.
    static let noonWindow: TimeInterval = 30 * 60

    /// How close each search brings its instant to the one it looks for (the sun's highest point, or the instant it
    /// reaches the target), in seconds.
    static let precision: TimeInterval = 0.001

    /// The most steps either search takes, so that each ends by construction. Golden-section search narrows the hour
    /// of the noon window to `precision` in 32 steps and bisection halves a whole day to it in 27, so a search still
    /// short of `precision` at the cap has gone wrong, and gives nil rather than a guess.
    static let iterationCap = 64

    let latitude: Double
    let longitude: Double
    /// The day's solar noon: the instant of the sun's highest altitude within `noonWindow` of the anchor.
    let noon: Date
    /// The sun's altitude at `noon`, in degrees.
    let noonAltitude: Double

    /// The solver for the day whose mean solar noon is `anchor`, at a place (longitude east): finds that day's solar
    /// noon. Nil when the search does not converge within `iterationCap` steps.
    init?(noonNear anchor: Date, latitude: Double, longitude: Double) {
        guard let noon = Self.highest(
            between: anchor.addingTimeInterval(-Self.noonWindow), and: anchor.addingTimeInterval(Self.noonWindow),
            altitude: { Self.altitude($0, latitude, longitude) }
        ) else { return nil }
        self.latitude = latitude
        self.longitude = longitude
        self.noon = noon
        noonAltitude = Self.altitude(noon, latitude, longitude)
    }

    /// The instant of the highest `altitude` between `low` and `high`, by golden-section search to `precision`
    /// seconds. Nil when `cap` steps do not get there.
    static func highest(
        between low: Date, and high: Date, precision: TimeInterval = precision, cap: Int = iterationCap,
        altitude: (Date) -> Double
    ) -> Date? {
        let ratio = (5.0.squareRoot() - 1) / 2
        var (low, high) = (low, high)
        var left = instant(between: high, low, at: ratio)
        var right = instant(between: low, high, at: ratio)
        var (leftAltitude, rightAltitude) = (altitude(left), altitude(right))
        for _ in 0..<cap {
            guard high.timeIntervalSince(low) > precision else { return instant(between: low, high, at: 0.5) }
            if leftAltitude > rightAltitude {
                (high, right, rightAltitude) = (right, left, leftAltitude)
                left = instant(between: high, low, at: ratio)
                leftAltitude = altitude(left)
            } else {
                (low, left, leftAltitude) = (left, right, rightAltitude)
                right = instant(between: low, high, at: ratio)
                rightAltitude = altitude(right)
            }
        }
        return high.timeIntervalSince(low) > precision ? nil : instant(between: low, high, at: 0.5)
    }

    /// The instant between `above` (where `altitude` is above `target`) and `below` (where it is not) at which it
    /// reaches `target`, by bisection to `precision` seconds. Nil when `cap` steps do not get there.
    static func crossing(
        from above: Date, to below: Date, target: Double, precision: TimeInterval = precision,
        cap: Int = iterationCap, altitude: (Date) -> Double
    ) -> Date? {
        var (above, below) = (above, below)
        for _ in 0..<cap {
            guard below.timeIntervalSince(above) > precision else { return instant(between: above, below, at: 0.5) }
            let middle = instant(between: above, below, at: 0.5)
            if altitude(middle) > target { above = middle } else { below = middle }
        }
        return below.timeIntervalSince(above) > precision ? nil : instant(between: above, below, at: 0.5)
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
    /// `factor`. Nil when there is no noon shadow (`targetAltitude`), when the sun is not below the target by
    /// `sunset`, so the crossing is not in between, or when the bisection does not converge (`crossing`).
    func asr(_ factor: ShadowFactor, before sunset: Date) -> Date? {
        guard let target = Self.targetAltitude(noonAltitude: noonAltitude, factor: factor),
              sunset > noon, altitude(sunset) < target
        else { return nil }
        // The sun is above the target at noon and below it at sunset, and goes down all the way between.
        return Self.crossing(from: noon, to: sunset, target: target, altitude: altitude)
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
