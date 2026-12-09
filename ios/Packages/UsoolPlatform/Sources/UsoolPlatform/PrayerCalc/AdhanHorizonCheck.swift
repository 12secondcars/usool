internal import Adhan
import Foundation

/// Adhan's sunrise and Maghrib checked against the sun before anything is worked out from them (doubt review,
/// 8 Dec 2026). Part of `AdhanPrayerCalculator`; `day(on:)` refuses a day `risesAndSetsWithTheSun` rejects.
extension AdhanPrayerCalculator {
    /// Where the sun's centre is at Adhan's sunrise and sunset (its Maghrib), in degrees: 50′ below the horizon, for
    /// refraction and the sun's radius (Adhan's `SolarTime`).
    static let horizon = -50.0 / 60

    /// How far from `horizon`, in degrees, the sun's centre may be at a sunrise or Maghrib Adhan gives
    /// (`crossesTheHorizon`). Where Adhan is right, the sun there is within about 0.13° of it: the time is rounded to
    /// the minute, half a minute either way, and the sun moves at most 0.25° a minute (at the equator). Sweeps of
    /// 2026 to 2028 and 2045 (58° to 72° every day, the world every fourth day; 8 Dec 2026) found the sun within
    /// 0.129° of it wherever Adhan's time was within 90 s of the sun's (by NOAA's equations), but anywhere from 0.004°
    /// to 15° off it where Adhan's time was not: on a day the sun only just sets it moves so slowly that a Maghrib
    /// many minutes early has it only hundredths of a degree up. The altitude alone does not tell those from right
    /// times, so `crossingWindow` does.
    static let horizonMargin = 0.2

    /// How close to a sunrise or Maghrib Adhan gives, in seconds, the sun must cross `horizon`: the QA plan's ±2 min
    /// parity tolerance (QA §4.5). Adhan's own time (before rounding) was within 2.5 s of NOAA's at or below 60° in
    /// the sweeps, so this binds only on the days the sun only just sets.
    static let crossingWindow: TimeInterval = 120

    /// How far past `horizon`, in degrees, the sun must be `crossingWindow` either side of a sunrise or Maghrib: the
    /// most `SunAltitude` may differ from NOAA's equations (`SunAltitudeTests`; it was within 0.011° of PyEphem in
    /// 150,000 samples to 89°, doubt review of 7 Dec 2026). Any sun within this of the device's crosses inside the
    /// window too, so a time that passes is within `crossingWindow` of the sun's own, whichever of them is right.
    static let crossingSlack = 0.02

    /// Whether Adhan's sunrise and Maghrib in `run`, and the next sunrise its night runs to (`nextSunrise`), are where
    /// the sun crosses `horizon` (`crossesTheHorizon`). Adhan solves for the sun at `horizon` in one step from the
    /// sun's place at 0h UTC, and near the days polar day begins and ends, where the sun only just sets, that step can
    /// land hours from it: a Maghrib with the sun 11° up and four hours to go, a sunrise an hour late (doubt review,
    /// 8 Dec 2026). Fajr, ʿAsr's bound, Maghrib and ʿIshaʾ all come from these three, and the night they span sets
    /// Fajr and ʿIshaʾ wherever the twilight-angle rule does, so where one misses the day is refused, not repaired.
    /// False too when Adhan has no times for the next day, so the night's end cannot be checked.
    static func risesAndSetsWithTheSun(_ run: Run, _ request: Request) -> Bool {
        guard crossesTheHorizon(at: run.sunrise, rising: true, request),
              crossesTheHorizon(at: run.maghrib, rising: false, request),
              let next = nextSunrise(request), next > run.maghrib
        else { return false }
        return crossesTheHorizon(at: next, rising: true, request)
    }

    /// Whether the sun's centre (`SunAltitude`) is within `horizonMargin` of `horizon` at `instant` and crosses it,
    /// rising or setting, within `crossingWindow` of it: on the near side by at least `crossingSlack` that long
    /// before, and on the far side by at least as much that long after.
    static func crossesTheHorizon(at instant: Date, rising: Bool, _ request: Request) -> Bool {
        func beyond(_ offset: TimeInterval) -> Double {
            let altitude = SunAltitude.degrees(
                at: instant.addingTimeInterval(offset), latitude: request.latitude, longitude: request.longitude
            )
            return (altitude - horizon) * (rising ? 1 : -1)
        }
        return abs(beyond(0)) <= horizonMargin
            && beyond(-crossingWindow) <= -crossingSlack
            && beyond(crossingWindow) >= crossingSlack
    }

    /// The next sunrise Adhan measures `request`'s night to, to the second: the sunrise of its run for the next day
    /// (`nextAdhanDate`), as `limits` reads it. Nil when Adhan has no times for the next day.
    static func nextSunrise(_ request: Request) -> Date? {
        var exact = request.method.parameters
        exact.rounding = .none
        guard let next = request.nextAdhanDate else { return nil }
        return PrayerTimes(coordinates: request.coordinates, date: next, calculationParameters: exact)?.sunrise
    }
}
