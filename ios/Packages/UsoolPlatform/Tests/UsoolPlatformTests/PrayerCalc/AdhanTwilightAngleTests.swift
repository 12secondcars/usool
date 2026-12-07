import Foundation
import Testing
@testable import UsoolPlatform

/// H-36 (b), decided by Josh on 7 Dec 2026 ("Yes, twilight angle"): the device bounds Fajr and ʿIshaʾ with Adhan
/// Swift's twilight-angle rule at every latitude. Fajr is no earlier than sunrise less angle/60 of the night, and
/// ʿIshaʾ no later than Maghrib plus angle/60 of it (a quarter of the night for ISNA's 15°). The night is Maghrib to
/// the next sunrise, as Adhan measures it.
@Suite("Adhan Swift's twilight-angle rule at every latitude")
struct AdhanTwilightAngleTests {
    let calculator = AdhanPrayerCalculator()

    /// Each method's Fajr and ʿIshaʾ angles, as Adhan's presets and islamicapi.com define them; ʿIshaʾ is nil where
    /// it is an interval after Maghrib (Umm al-Qura), which no high-latitude rule bounds.
    static func angles(_ method: AdhanPrayerCalculator.Method) -> (fajr: Double, isha: Double?) {
        switch method {
        case .karachi: (18, 18)
        case .isna: (15, 15)
        case .muslimWorldLeague: (18, 17)
        case .ummAlQura: (18.5, nil)
        case .egyptian: (19.5, 17.5)
        }
    }

    /// The sun's altitude in degrees at an instant and place, from the Astronomical Almanac's low-precision formulae
    /// (about 0.01° from 1950 to 2050), so the checks below do not lean on Adhan's own astronomy. Longitude is east.
    static func sunAltitude(at instant: Date, latitude: Double, longitude: Double) -> Double {
        let days = instant.timeIntervalSince1970 / 86_400 - 10_957.5 // since J2000.0, 2000-01-01 12:00
        let radians = Double.pi / 180
        let meanAnomaly = (357.528 + 0.985_600_3 * days) * radians
        let eclipticLongitude = (280.460 + 0.985_647_4 * days + 1.915 * sin(meanAnomaly)
            + 0.020 * sin(2 * meanAnomaly)) * radians
        let obliquity = (23.439 - 0.000_000_4 * days) * radians
        let rightAscension = atan2(cos(obliquity) * sin(eclipticLongitude), cos(eclipticLongitude))
        let declination = asin(sin(obliquity) * sin(eclipticLongitude))
        let sidereal = (280.460_618_37 + 360.985_647_366_29 * days) * radians
        let hourAngle = sidereal + longitude * radians - rightAscension
        let phi = latitude * radians
        return asin(sin(phi) * sin(declination) + cos(phi) * cos(declination) * cos(hourAngle)) / radians
    }

    /// The lowest the sun gets over both nights of a day: from 12 hours before its Fajr to 12 hours after its
    /// Maghrib, sampled each minute.
    static func lowestAltitude(of day: AdhanPrayerCalculator.Day, latitude: Double, longitude: Double) -> Double {
        let start = day.fajr.addingTimeInterval(-12 * 3_600)
        let minutes = Int(day.maghrib.timeIntervalSince(start) / 60) + 12 * 60
        return (0...minutes).map {
            sunAltitude(at: start.addingTimeInterval(Double($0) * 60), latitude: latitude, longitude: longitude)
        }.min() ?? 0
    }

    func day(
        _ date: DateComponents, latitude: Double, longitude: Double, zone: TimeZone,
        method: AdhanPrayerCalculator.Method
    ) -> AdhanPrayerCalculator.Day? {
        calculator.day(on: date, latitude: latitude, longitude: longitude, timeZone: zone, method: method)
    }

    // MARK: The rule

    /// A place and date where the sun never gets as far below the horizon as the method's Fajr angle, nor, when
    /// `ishaUnreached`, as its ʿIshaʾ angle: whatever the device shows for those comes from the rule.
    struct Unreached: Sendable, CustomTestStringConvertible {
        let name: String
        let latitude: Double
        let longitude: Double
        let zone: String
        let date: DateComponents
        let method: AdhanPrayerCalculator.Method
        let ishaUnreached: Bool
        var testDescription: String { name }
    }

    static let unreached = [
        Unreached(name: "Iqaluit 63.7°N, 21 Jun 2027, ISNA", latitude: 63.7467, longitude: -68.5170,
                  zone: "America/Iqaluit", date: DateComponents(year: 2027, month: 6, day: 21), method: .isna,
                  ishaUnreached: true),
        Unreached(name: "Iqaluit 63.7°N, 21 Jun 2027, Karachi", latitude: 63.7467, longitude: -68.5170,
                  zone: "America/Iqaluit", date: DateComponents(year: 2027, month: 6, day: 21), method: .karachi,
                  ishaUnreached: true),
        Unreached(name: "Iqaluit 63.7°N, 21 Jun 2027, Umm al-Qura (ʿIshaʾ an interval)", latitude: 63.7467,
                  longitude: -68.5170, zone: "America/Iqaluit", date: DateComponents(year: 2027, month: 6, day: 21),
                  method: .ummAlQura, ishaUnreached: false),
        Unreached(name: "Edmonton 53.5°N, 21 Jun 2027, ISNA", latitude: 53.5461, longitude: -113.4938,
                  zone: "America/Edmonton", date: DateComponents(year: 2027, month: 6, day: 21), method: .isna,
                  ishaUnreached: true),
        Unreached(name: "London 51.5°N, 21 Jun 2027, Muslim World League", latitude: 51.5074, longitude: -0.1278,
                  zone: "Europe/London", date: DateComponents(year: 2027, month: 6, day: 21),
                  method: .muslimWorldLeague, ishaUnreached: true),
        Unreached(name: "Punta Arenas 53.2°S, 2 Jan 2027, ISNA", latitude: -53.1638, longitude: -70.9171,
                  zone: "America/Punta_Arenas", date: DateComponents(year: 2027, month: 1, day: 2), method: .isna,
                  ishaUnreached: true),
        Unreached(name: "47.5°N, 21 Jun 2027, Egyptian (Fajr's 19.5° only)", latitude: 47.5, longitude: 9.7,
                  zone: "Europe/Vienna", date: DateComponents(year: 2027, month: 6, day: 21), method: .egyptian,
                  ishaUnreached: false),
        Unreached(name: "47.5°S, 21 Dec 2027, Egyptian (Fajr's 19.5° only)", latitude: -47.5, longitude: -72.0,
                  zone: "America/Santiago", date: DateComponents(year: 2027, month: 12, day: 21), method: .egyptian,
                  ishaUnreached: false),
    ]

    @Test("H-36 sun short of the angle: Fajr is sunrise less angle/60 of the night, ʿIshaʾ Maghrib plus that",
          arguments: unreached)
    func ruleGivesTheTimes(_ place: Unreached) throws {
        let zone = try #require(TimeZone(identifier: place.zone))
        let today = try #require(day(
            place.date, latitude: place.latitude, longitude: place.longitude, zone: zone, method: place.method
        ))
        var next = place.date
        next.day = (next.day ?? 0) + 1
        let tomorrow = try #require(day(
            next, latitude: place.latitude, longitude: place.longitude, zone: zone, method: place.method
        ))
        let angles = Self.angles(place.method)
        let lowest = Self.lowestAltitude(of: today, latitude: place.latitude, longitude: place.longitude)
        #expect(lowest > -angles.fajr + 0.3, "the sun gets to \(lowest)°")
        let night = tomorrow.sunrise.timeIntervalSince(today.maghrib)
        // Three times each rounded to the minute: up to 30 s each, plus a fraction of the night's minute.
        #expect(abs(today.sunrise.timeIntervalSince(today.fajr) - angles.fajr / 60 * night) <= 90)
        #expect(today.highLatitude?.rule == .twilightAngle)
        #expect(today.highLatitude?.fajr == true)
        if place.ishaUnreached, let isha = angles.isha {
            #expect(lowest > -isha + 0.3, "the sun gets to \(lowest)°")
            #expect(abs(today.isha.timeIntervalSince(today.maghrib) - isha / 60 * night) <= 90)
            #expect(today.highLatitude?.isha == true)
        }
    }

    // MARK: The note

    @Test("H-36 Vancouver 21 Jun 2027: the sun reaches 15°, but the rule still sets Fajr and ʿIshaʾ, and says so")
    func vancouverMidsummer() throws {
        let latitude = 49.2827
        let longitude = -123.1207
        let zone = try #require(TimeZone(identifier: "America/Vancouver"))
        let today = try #require(day(
            DateComponents(year: 2027, month: 6, day: 21), latitude: latitude, longitude: longitude, zone: zone,
            method: .isna
        ))
        #expect(Self.lowestAltitude(of: today, latitude: latitude, longitude: longitude) < -15.5)
        // At the rule's times the sun is still well short of 15° below the horizon.
        #expect(Self.sunAltitude(at: today.fajr, latitude: latitude, longitude: longitude) > -14.5)
        #expect(Self.sunAltitude(at: today.isha, latitude: latitude, longitude: longitude) > -14.5)
        #expect(today.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: true))
    }

    @Test("H-36 London 21 Mar 2027 (Muslim World League): the sun's own angles give Fajr and ʿIshaʾ, so no note")
    func londonEquinox() throws {
        let latitude = 51.5074
        let longitude = -0.1278
        let zone = try #require(TimeZone(identifier: "Europe/London"))
        let today = try #require(day(
            DateComponents(year: 2027, month: 3, day: 21), latitude: latitude, longitude: longitude, zone: zone,
            method: .muslimWorldLeague
        ))
        #expect(abs(Self.sunAltitude(at: today.fajr, latitude: latitude, longitude: longitude) + 18) <= 0.3)
        #expect(abs(Self.sunAltitude(at: today.isha, latitude: latitude, longitude: longitude) + 17) <= 0.3)
        #expect(today.highLatitude == nil)
    }

    /// What the sweep below found for one method.
    struct Tally {
        var rule = 0
        var sun = 0
        var tooClose = 0
        var outOfOrder = 0
        var angleMisses: [String] = []
        var wrong: [String] = []
    }

    static let sweepNorth = [0, 21.42, 35, 43.65, 47.5, 48, 49.28, 51.5, 53.55, 55, 58, 60, 62, 63.75]
    static let sweepSouth = [-33.92, -47.5, -50, -53.16, -55]

    /// Recorded for Josh (H-36), not tuned. Where the sun only just reaches the ʿIshaʾ angle, Adhan's one-step
    /// solution for that angle can put ʿIshaʾ well before the sun gets there: Egyptian, 58°N, 14 Aug 2027 (day 225)
    /// gives 10:34 PM with the sun 13.4° below the horizon, not 17.5°. That is earlier than the twilight-angle bound
    /// (10:51 PM), so Adhan keeps it, and the note rightly does not name the rule. The twilight angle's looser bound
    /// lets more of these through than the seventh of the night did: on a grid from 40° to 66° north and south
    /// (every 0.25°, five methods, 2027) 24 ʿIshaʾ days, against 7 with the old rule; none for Fajr.
    static let knownAngleMisses: [AdhanPrayerCalculator.Method: [String]] = [.egyptian: ["58.0° day 225 ʿIshaʾ"]]

    /// One prayer of one day in the sweep: the device's time, the twilight-angle bound worked out from the day's own
    /// sunrise, Maghrib and next sunrise, the method's angle, and whether the note names the prayer.
    struct Judged {
        let label: String
        let time: Date
        let bound: Date
        let angle: Double
        let noted: Bool
    }

    /// Judges one prayer of one day against the sun. Where the sun is well short of the angle at the device's time,
    /// the angle cannot have given that time: if it is the rule's bound, the rule gave it; if not, Adhan's angle
    /// solution missed (recorded above). Where the sun is at the angle and the time is minutes from the rule's
    /// bound, the angle gave it. Anything between is too close to call and is counted, not judged.
    static func judge(_ prayer: Judged, latitude: Double, longitude: Double, into tally: inout Tally) {
        let (label, angle, noted) = (prayer.label, prayer.angle, prayer.noted)
        let altitude = sunAltitude(at: prayer.time, latitude: latitude, longitude: longitude)
        let fromBound = abs(prayer.time.timeIntervalSince(prayer.bound))
        if altitude > -angle + 0.5, fromBound <= 90 {
            tally.rule += 1
            if !noted { tally.wrong.append("\(label): the rule's time (sun at \(altitude)°), no note") }
        } else if altitude > -angle + 0.5 {
            tally.angleMisses.append(label)
            if noted { tally.wrong.append("\(label): Adhan's angle solution, noted as the rule's") }
        } else if abs(altitude + angle) <= 0.3, fromBound > 180 {
            tally.sun += 1
            if noted { tally.wrong.append("\(label): the sun's time, noted") }
        } else if altitude < -angle - 0.3 {
            tally.wrong.append("\(label): the sun is \(altitude)° at the device's time, below the angle")
        } else {
            tally.tooClose += 1
        }
    }

    @Test("H-36 through 2027, 55°S to 63.75°N: the note names the twilight angle exactly when the rule set a time",
          arguments: AdhanPrayerCalculator.Method.allCases)
    func noteIsExact(method: AdhanPrayerCalculator.Method) throws {
        let tally = try sweep(method)
        #expect(tally.wrong.isEmpty, "\(tally.wrong.count) wrong, first: \(tally.wrong.prefix(5))")
        #expect(tally.angleMisses == Self.knownAngleMisses[method] ?? [])
        // Both answers occur, and almost every prayer is judged.
        #expect(tally.rule > 100, "\(tally.rule) times from the rule")
        #expect(tally.sun > 1_000, "\(tally.sun) times from the sun")
        let judged = tally.rule + tally.sun
        #expect(Double(tally.tooClose) <= 0.02 * Double(judged), "\(tally.tooClose) too close of \(judged) judged")
    }

    /// Every day of 2027 at the sweep's latitudes, judged by `judge`.
    func sweep(_ method: AdhanPrayerCalculator.Method) throws -> Tally {
        let angles = Self.angles(method)
        let places = Self.sweepNorth.map { ($0, -68.5170, "America/Iqaluit") }
            + Self.sweepSouth.map { ($0, -70.9171, "America/Punta_Arenas") }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        var tally = Tally()
        for (latitude, longitude, zoneName) in places {
            let zone = try #require(TimeZone(identifier: zoneName))
            let days = (0...365).map { offset in
                day(
                    utc.dateComponents([.year, .month, .day], from: start.addingTimeInterval(Double(offset) * 86_400)),
                    latitude: latitude, longitude: longitude, zone: zone, method: method
                )
            }
            for (offset, pair) in zip(days, days.dropFirst()).enumerated() {
                guard let today = pair.0, let tomorrow = pair.1 else { continue }
                let order = [today.fajr, today.sunrise, today.zuhr, today.asr, today.maghrib, today.isha]
                // The domain refuses a day out of order (AdhanNightTests.knownOutOfOrder), so it is never shown.
                guard zip(order, order.dropFirst()).allSatisfy({ $0 < $1 }) else {
                    tally.outOfOrder += 1
                    continue
                }
                if let note = today.highLatitude, note.rule != .twilightAngle {
                    tally.wrong.append("\(latitude)° day \(offset): the note names \(note.rule)")
                }
                let night = tomorrow.sunrise.timeIntervalSince(today.maghrib)
                let label = "\(latitude)° day \(offset)"
                let fajr = Judged(
                    label: "\(label) Fajr", time: today.fajr,
                    bound: today.sunrise.addingTimeInterval(-angles.fajr / 60 * night), angle: angles.fajr,
                    noted: today.highLatitude?.fajr == true
                )
                Self.judge(fajr, latitude: latitude, longitude: longitude, into: &tally)
                if let isha = angles.isha {
                    let judged = Judged(
                        label: "\(label) ʿIshaʾ", time: today.isha,
                        bound: today.maghrib.addingTimeInterval(isha / 60 * night), angle: isha,
                        noted: today.highLatitude?.isha == true
                    )
                    Self.judge(judged, latitude: latitude, longitude: longitude, into: &tally)
                } else if today.highLatitude?.isha == true {
                    tally.wrong.append("\(label) ʿIshaʾ: an interval after Maghrib, noted as the rule's")
                }
            }
        }
        return tally
    }

    // MARK: Gotchas that depend on Fajr and ʿIshaʾ

    /// The shape the domain's after-midnight stubs (Anchorage, Reykjavik) model still holds with the new rule.
    @Test("PR-4 twilight angle: late-June ʿIshaʾ is still after local midnight (Anchorage, Reykjavik)", arguments: [
            ZonedPlace(name: "Anchorage", latitude: 61.2181, longitude: -149.9003, zone: "America/Anchorage"),
            ZonedPlace(name: "Reykjavik", latitude: 64.1466, longitude: -21.9426, zone: "Atlantic/Reykjavik"),
        ])
    func ishaAfterMidnight(_ place: ZonedPlace) throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let today = try #require(day(
            date, latitude: place.latitude, longitude: place.longitude, zone: place.timeZone, method: .isna
        ))
        var next = date
        next.day = 22
        let tomorrow = try #require(day(
            next, latitude: place.latitude, longitude: place.longitude, zone: place.timeZone, method: .isna
        ))
        #expect(place.civilDate(of: today.isha) == next)
        #expect(today.maghrib < today.isha)
        #expect(today.isha < tomorrow.fajr)
    }
}
