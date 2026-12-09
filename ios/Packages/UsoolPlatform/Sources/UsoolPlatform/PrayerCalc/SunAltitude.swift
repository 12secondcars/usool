import Foundation

/// How high the sun is, so `AdhanPrayerCalculator` can check a time Adhan worked out from an angle against the sun
/// itself, with astronomy that is not Adhan's.
enum SunAltitude {
    /// The sun's geometric altitude in degrees (below the horizon is negative) at an instant and place, longitude
    /// east. The sun's right ascension and declination are the US Naval Observatory's "Approximate Solar
    /// Coordinates" (about 1′ within two centuries of 2000) and the sidereal time its "Approximate Sidereal Time" at
    /// 0h UT carried through the day (aa.usno.navy.mil/faq/sun_approx and /faq/GAST, checked 7 Dec 2026).
    static func degrees(at instant: Date, latitude: Double, longitude: Double) -> Double {
        let radians = Double.pi / 180
        let days = instant.timeIntervalSince1970 / 86_400 - 10_957.5 // D = JD - 2451545.0
        let meanAnomaly = (357.529 + 0.985_600_28 * days) * radians
        let meanLongitude = 280.459 + 0.985_647_36 * days
        let eclipticLongitude = (meanLongitude + 1.915 * sin(meanAnomaly) + 0.020 * sin(2 * meanAnomaly)) * radians
        let obliquity = (23.439 - 0.000_000_36 * days) * radians
        let rightAscension = atan2(cos(obliquity) * sin(eclipticLongitude), cos(eclipticLongitude))
        let declination = asin(sin(obliquity) * sin(eclipticLongitude))
        let siderealTime = 15 * (18.697_375 + 24.065_709_824_279 * days) * radians
        let hourAngle = siderealTime + longitude * radians - rightAscension
        let phi = latitude * radians
        return asin(sin(phi) * sin(declination) + cos(phi) * cos(declination) * cos(hourAngle)) / radians
    }
}
