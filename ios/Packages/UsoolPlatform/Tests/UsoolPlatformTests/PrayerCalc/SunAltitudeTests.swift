import Foundation
import Testing
@testable import UsoolPlatform

/// The sun's position from a different series than `SunAltitude`'s, so tests that judge the device against the sun
/// lean neither on Adhan's astronomy nor on the guard's: NOAA's solar calculator equations (Meeus, Astronomical
/// Algorithms, ch. 25, with the apparent longitude and the nutation term in the obliquity). Longitude is east.
enum SolarOracle {
    static func altitude(at instant: Date, latitude: Double, longitude: Double) -> Double {
        let radians = Double.pi / 180
        let julianDay = instant.timeIntervalSince1970 / 86_400 + 2_440_587.5
        let centuries = (julianDay - 2_451_545) / 36_525
        let meanLongitude = (280.466_46 + centuries * (36_000.769_83 + centuries * 0.000_303_2))
            .truncatingRemainder(dividingBy: 360)
        let meanAnomaly = 357.529_11 + centuries * (35_999.050_29 - 0.000_153_7 * centuries)
        let center = sin(meanAnomaly * radians) * (1.914_602 - centuries * (0.004_817 + 0.000_014 * centuries))
            + sin(2 * meanAnomaly * radians) * (0.019_993 - 0.000_101 * centuries)
            + sin(3 * meanAnomaly * radians) * 0.000_289
        let node = 125.04 - 1_934.136 * centuries
        let apparentLongitude = meanLongitude + center - 0.005_69 - 0.004_78 * sin(node * radians)
        let meanObliquity = 23 + (26 + (21.448 - centuries * (46.815 + centuries * (0.000_59
            - centuries * 0.001_813))) / 60) / 60
        let obliquity = meanObliquity + 0.002_56 * cos(node * radians)
        let declination = asin(sin(obliquity * radians) * sin(apparentLongitude * radians))
        let rightAscension = atan2(
            cos(obliquity * radians) * sin(apparentLongitude * radians), cos(apparentLongitude * radians)
        )
        let sidereal = 280.460_618_37 + 360.985_647_366_29 * (julianDay - 2_451_545)
            + 0.000_387_933 * centuries * centuries - centuries * centuries * centuries / 38_710_000
        let hourAngle = (sidereal + longitude) * radians - rightAscension
        let phi = latitude * radians
        return asin(sin(phi) * sin(declination) + cos(phi) * cos(declination) * cos(hourAngle)) / radians
    }

    /// The first instant after `start` (or before it, going back) at which the sun is `angle` degrees below the
    /// horizon, found every 20 s and then halved down to a few milliseconds; nil when the sun turns back first.
    static func crossing(
        from start: Date, angle: Double, latitude: Double, longitude: Double, forward: Bool
    ) -> Date? {
        let step: Double = forward ? 20 : -20
        var time = start
        var previous = altitude(at: time, latitude: latitude, longitude: longitude)
        for _ in 0..<(18 * 180) {
            let next = time.addingTimeInterval(step)
            let height = altitude(at: next, latitude: latitude, longitude: longitude)
            if height <= -angle {
                var (outside, inside) = (time, next)
                for _ in 0..<20 {
                    let middle = Date(
                        timeIntervalSince1970: (outside.timeIntervalSince1970 + inside.timeIntervalSince1970) / 2
                    )
                    if altitude(at: middle, latitude: latitude, longitude: longitude) <= -angle {
                        inside = middle
                    } else {
                        outside = middle
                    }
                }
                return inside
            }
            if height > previous { return nil }
            previous = height
            time = next
        }
        return nil
    }
}

@Suite("The sun's altitude the angle guard reads")
struct SunAltitudeTests {
    @Test("Within 0.02° of NOAA's equations every 7 h 13 min from 2026 to 2036, 66°S to 66°N, round the world")
    func agreesWithTheOracle() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2026, month: 1, day: 1)))
        let latitudes = [-66.0, -55, -45, -20, 0, 20, 45, 52.36, 58, 63.7467, 66]
        let longitudes = [-171.7667, -149.9003, -68.5170, -0.1278, 13.4050, 55.27, 151.2093, 179.9]
        var worst = 0.0
        var instant = start
        while instant < start.addingTimeInterval(10 * 365.25 * 86_400) {
            for latitude in latitudes {
                for longitude in longitudes {
                    let gap = abs(
                        SunAltitude.degrees(at: instant, latitude: latitude, longitude: longitude)
                            - SolarOracle.altitude(at: instant, latitude: latitude, longitude: longitude)
                    )
                    worst = max(worst, gap)
                }
            }
            instant.addTimeInterval(7 * 3_600 + 13 * 60)
        }
        #expect(worst <= 0.02, "worst \(worst)°")
    }

    /// Ties the helper to Adhan's conventions (east longitude, a geometric altitude): Adhan puts sunrise and sunset
    /// where the sun is 50′ below the horizon, and ISNA's Fajr and ʿIshaʾ where it is 15° below. Each time is
    /// rounded to the minute, in which the sun moves under 0.2° in Toronto.
    @Test("At Adhan's sunrise and Maghrib the sun is 50′ below the horizon, at its Fajr and ʿIshaʾ 15° (Toronto)")
    func matchesAdhan() throws {
        let latitude = 43.6532
        let longitude = -79.3832
        let day = try #require(AdhanPrayerCalculator().day(
            on: DateComponents(year: 2026, month: 11, day: 29), latitude: latitude, longitude: longitude,
            timeZone: TimeZone(identifier: "America/Toronto")!, method: .isna
        ))
        func altitude(_ instant: Date) -> Double {
            SunAltitude.degrees(at: instant, latitude: latitude, longitude: longitude)
        }
        #expect(abs(altitude(day.sunrise) + 50.0 / 60) <= 0.2)
        #expect(abs(altitude(day.maghrib) + 50.0 / 60) <= 0.2)
        #expect(abs(altitude(day.fajr) + 15) <= 0.2)
        #expect(abs(altitude(day.isha) + 15) <= 0.2)
        #expect(altitude(day.zuhr) > 20)
    }
}
