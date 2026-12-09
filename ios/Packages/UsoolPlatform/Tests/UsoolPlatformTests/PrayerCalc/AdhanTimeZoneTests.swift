import Foundation
import Testing
@testable import UsoolPlatform

/// A place and the zone its clocks keep.
struct ZonedPlace: Sendable, CustomTestStringConvertible {
    let name: String
    let latitude: Double
    let longitude: Double
    let zone: String

    var testDescription: String { name }
    var timeZone: TimeZone { TimeZone(identifier: zone)! }

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    /// The civil date an instant falls on, on this place's clock.
    func civilDate(of instant: Date) -> DateComponents {
        calendar.dateComponents([.year, .month, .day], from: instant)
    }

    /// Hours past midnight on the place's local mean solar time (its longitude, not its zone), 0 ..< 24.
    func meanSolarHour(of instant: Date) -> Double {
        let hours = (instant.timeIntervalSince1970 / 3_600 + longitude / 15).truncatingRemainder(dividingBy: 24)
        return hours < 0 ? hours + 24 : hours
    }
}

@Suite("Adhan Swift on the place's own clock")
struct AdhanTimeZoneTests {
    let calculator = AdhanPrayerCalculator()

    /// Both sides of the date line, and clocks set far from the sun (Kashgar keeps Beijing time).
    static let dateLine = [
        ZonedPlace(name: "Apia, UTC+13 at 171.8°W", latitude: -13.8333, longitude: -171.7667, zone: "Pacific/Apia"),
        ZonedPlace(name: "Pago Pago, UTC-11 at 170.7°W", latitude: -14.2756, longitude: -170.7020,
                   zone: "Pacific/Pago_Pago"),
        ZonedPlace(name: "Kiritimati, UTC+14 at 157.4°W", latitude: 1.8721, longitude: -157.4278,
                   zone: "Pacific/Kiritimati"),
        ZonedPlace(name: "Nukualofa, UTC+13 at 175.2°W", latitude: -21.1394, longitude: -175.2049,
                   zone: "Pacific/Tongatapu"),
        ZonedPlace(name: "Honolulu, UTC-10", latitude: 21.3069, longitude: -157.8583, zone: "Pacific/Honolulu"),
        ZonedPlace(name: "Auckland, UTC+12 and +13", latitude: -36.8485, longitude: 174.7633, zone: "Pacific/Auckland"),
        ZonedPlace(name: "Tokyo, UTC+9", latitude: 35.6762, longitude: 139.6503, zone: "Asia/Tokyo"),
        ZonedPlace(name: "Toronto, UTC-5 and -4", latitude: 43.6532, longitude: -79.3832, zone: "America/Toronto"),
        ZonedPlace(name: "Kashgar on Beijing time, UTC+8 at 76°E", latitude: 39.4704, longitude: 75.9898,
                   zone: "Asia/Shanghai"),
        ZonedPlace(name: "Reykjavik, UTC+0 at 21.9°W", latitude: 64.1466, longitude: -21.9426,
                   zone: "Atlantic/Reykjavik"),
    ]

    /// Zones 30 or 45 minutes off the hour, two of them with daylight saving.
    static let partHour = [
        ZonedPlace(name: "Kathmandu, UTC+5:45", latitude: 27.7172, longitude: 85.3240, zone: "Asia/Kathmandu"),
        ZonedPlace(name: "Delhi, UTC+5:30", latitude: 28.6139, longitude: 77.2090, zone: "Asia/Kolkata"),
        ZonedPlace(name: "St John's, UTC-3:30 and -2:30", latitude: 47.5615, longitude: -52.7126,
                   zone: "America/St_Johns"),
        ZonedPlace(name: "Adelaide, UTC+9:30 and +10:30", latitude: -34.9285, longitude: 138.6007,
                   zone: "Australia/Adelaide"),
        ZonedPlace(name: "Eucla, UTC+8:45", latitude: -31.6772, longitude: 128.8890, zone: "Australia/Eucla"),
        ZonedPlace(name: "Chatham Islands, UTC+12:45 and +13:45 at 176.6°W", latitude: -43.9535, longitude: -176.5597,
                   zone: "Pacific/Chatham"),
    ]

    /// Every civil date of 2027 on the place's clock.
    static func dates2027() -> [DateComponents] {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = utc.date(from: DateComponents(year: 2027, month: 1, day: 1))!
        return (0..<365).map { offset in
            utc.dateComponents([.year, .month, .day], from: utc.date(byAdding: .day, value: offset, to: start)!)
        }
    }

    @Test("PR-9 every day of 2027, the device's times fall on the requested date on the place's own clock",
          arguments: dateLine + partHour)
    func timesFallOnTheRequestedDate(_ place: ZonedPlace) throws {
        var problems: [String] = []
        var previousZuhr: Date?
        for date in Self.dates2027() {
            let label = "\(date.month ?? 0)/\(date.day ?? 0)"
            guard let day = calculator.day(
                on: date, latitude: place.latitude, longitude: place.longitude, timeZone: place.timeZone,
                method: .isna
            ) else {
                problems.append("\(label): no times")
                previousZuhr = nil
                continue
            }
            let morning = [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi]
            if let stray = morning.first(where: { place.civilDate(of: $0) != date }) {
                problems.append("\(label): \(place.civilDate(of: stray)) on the place's clock")
            }
            // Maghrib and ʿIshaʾ may run past midnight (Reykjavik in June), onto the next date and no further.
            let midnight = try #require(place.calendar.date(from: date))
            let nextMidnight = try #require(place.calendar.date(byAdding: .day, value: 1, to: midnight))
            let nextDate = place.civilDate(of: nextMidnight)
            if [day.maghrib, day.isha].contains(where: { ![date, nextDate].contains(place.civilDate(of: $0)) }) {
                problems.append("\(label): Maghrib or ʿIshaʾ off the date")
            }
            // Zuhr is the sun's noon: within 20 min of 12:00 local mean solar time (equation of time, plus the
            // preset's minute), whatever the zone says.
            let solar = place.meanSolarHour(of: day.zuhr)
            if abs(solar - 12) > 20.0 / 60 {
                problems.append("\(label): Zuhr at \(solar) h mean solar time")
            }
            // Consecutive dates give consecutive noons: no day skipped or repeated, even across a zone change.
            if let previousZuhr, abs(day.zuhr.timeIntervalSince(previousZuhr) - 86_400) > 60 {
                problems.append("\(label): \(day.zuhr.timeIntervalSince(previousZuhr) / 3_600) h after the last Zuhr")
            }
            previousZuhr = day.zuhr
        }
        #expect(problems.isEmpty, "\(problems.count) days, first: \(problems.prefix(3))")
    }

    @Test("PR-9 Apia and Pago Pago, a degree apart across the date line: each 29 Nov is its own, a day apart")
    func dateLineNeighbours() throws {
        let date = DateComponents(year: 2026, month: 11, day: 29)
        let apia = Self.dateLine[0]
        let pagoPago = Self.dateLine[1]
        let apiaDay = try #require(calculator.day(
            on: date, latitude: apia.latitude, longitude: apia.longitude, timeZone: apia.timeZone, method: .isna
        ))
        let pagoPagoDay = try #require(calculator.day(
            on: date, latitude: pagoPago.latitude, longitude: pagoPago.longitude, timeZone: pagoPago.timeZone,
            method: .isna
        ))
        #expect(apia.civilDate(of: apiaDay.zuhr) == date)
        #expect(pagoPago.civilDate(of: pagoPagoDay.zuhr) == date)
        // Pago Pago is 1.06° east of Apia, so its noon is about 4 min sooner in the day, one whole day later
        // (give or take the minute rounding and a day's drift in the equation of time).
        let apart = pagoPagoDay.zuhr.timeIntervalSince(apiaDay.zuhr)
        #expect(abs(apart - (86_400 - 1.0647 * 4 * 60)) <= 90, "\(apart / 3_600) h")
    }

    @Test("The zone decides the day: 29 Nov on a UTC clock at Apia's longitude is the noon Apia calls 30 Nov")
    func zoneChangesTheAnswer() throws {
        let date = DateComponents(year: 2026, month: 11, day: 29)
        let apia = Self.dateLine[0]
        let onApiaClock = try #require(calculator.day(
            on: date, latitude: apia.latitude, longitude: apia.longitude, timeZone: apia.timeZone, method: .isna
        ))
        let onUTC = try #require(calculator.day(
            on: date, latitude: apia.latitude, longitude: apia.longitude, timeZone: .gmt, method: .isna
        ))
        // At 171.8°W, 29 Nov on a UTC clock is the solar day that Apia's own clock calls 30 Nov.
        #expect(abs(onUTC.zuhr.timeIntervalSince(onApiaClock.zuhr) - 86_400) <= 90)
        #expect(apia.civilDate(of: onUTC.zuhr) == DateComponents(year: 2026, month: 11, day: 30))
    }
}
