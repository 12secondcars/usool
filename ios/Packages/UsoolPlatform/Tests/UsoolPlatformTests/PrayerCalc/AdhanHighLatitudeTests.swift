import Foundation
import Testing
@testable import UsoolPlatform

@Suite("Adhan Swift at high latitudes")
struct AdhanHighLatitudeTests {
    let calculator = AdhanPrayerCalculator()
    static let iqaluit = (latitude: 63.7467, longitude: -68.5170)
    static let iqaluitZone = TimeZone(identifier: "America/Iqaluit")!
    static let torontoZone = TimeZone(identifier: "America/Toronto")!

    func order(_ day: AdhanPrayerCalculator.Day) -> [Date] {
        [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi, day.maghrib, day.isha]
    }

    @Test("PR-8 Iqaluit 2027-06-21: the twilight-angle rule sets Fajr and ʿIshaʾ, and says so")
    func iqaluitMidsummer() throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let day = try #require(calculator.day(
            on: date, latitude: Self.iqaluit.latitude, longitude: Self.iqaluit.longitude, timeZone: Self.iqaluitZone,
            method: .isna
        ))
        let order = order(day)
        #expect(zip(order, order.dropFirst()).allSatisfy { $0 < $1 })
        #expect(day.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: true))

        // The sun never gets 15° below the horizon there in June; the night is sunset to tomorrow's sunrise, and
        // ISNA's 15° makes the rule's share of it 15/60, a quarter.
        let tomorrow = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 6, day: 22),
            latitude: Self.iqaluit.latitude, longitude: Self.iqaluit.longitude, timeZone: Self.iqaluitZone,
            method: .isna
        ))
        let quarter = tomorrow.sunrise.timeIntervalSince(day.maghrib) / 4
        #expect(abs(day.sunrise.timeIntervalSince(day.fajr) - quarter) <= 60)
        #expect(abs(day.isha.timeIntervalSince(day.maghrib) - quarter) <= 60)
        #expect(clockText(day.fajr, zone: "America/Iqaluit") == "1:23 AM")
        #expect(clockText(day.isha, zone: "America/Iqaluit") == "11:48 PM")
    }

    @Test("Toronto keeps the sun's own Fajr and ʿIshaʾ: no rule, no note, in midsummer or midwinter", arguments: [
        DateComponents(year: 2027, month: 6, day: 21),
        DateComponents(year: 2026, month: 11, day: 29),
    ])
    func torontoHasNoNote(date: DateComponents) throws {
        let day = try #require(calculator.day(
            on: date, latitude: 43.6532, longitude: -79.3832, timeZone: Self.torontoZone, method: .isna
        ))
        #expect(day.highLatitude == nil)
    }

    // At the June solstice the sun gets no lower than 90 - 47.5 - 23.44 = 19.06° below the horizon, short of the
    // Egyptian method's 19.5° Fajr angle. ʿIshaʾ's 17.5° is still reached, but after the rule's bound (Maghrib plus
    // 17.5/60 of the night), so the rule sets ʿIshaʾ too.
    @Test("Below 48° the rule is the same twilight angle, and it applies (Egyptian, 47.5°N in June)")
    func twilightAngleBelow48() throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let day = try #require(calculator.day(
            on: date, latitude: 47.5, longitude: 9.7, timeZone: TimeZone(identifier: "Europe/Vienna")!,
            method: .egyptian
        ))
        #expect(day.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: true))
    }

    @Test("Umm al-Qura sets ʿIshaʾ 90 min after Maghrib, so only Fajr can be set by the rule")
    func ummAlQuraIshaIsAnInterval() throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let day = try #require(calculator.day(
            on: date, latitude: Self.iqaluit.latitude, longitude: Self.iqaluit.longitude, timeZone: Self.iqaluitZone,
            method: .ummAlQura
        ))
        #expect(day.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: false))
        #expect(day.isha.timeIntervalSince(day.maghrib) == 90 * 60)
    }

    @Test("From 55° to 65° every prayer is defined and in order on every day of 2027",
          arguments: Array(stride(from: 55.0, through: 65.0, by: 0.5)))
    func sweepEveryDayDefined(latitude: Double) throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        var undefined: [String] = []
        for offset in 0..<365 {
            let date = try #require(utc.date(byAdding: .day, value: offset, to: start))
            let civil = utc.dateComponents([.year, .month, .day], from: date)
            guard let day = calculator.day(
                on: civil, latitude: latitude, longitude: -68.5170, timeZone: Self.iqaluitZone, method: .isna
            ) else {
                undefined.append("\(civil.month ?? 0)/\(civil.day ?? 0) undefined")
                continue
            }
            let order = order(day)
            if !zip(order, order.dropFirst()).allSatisfy({ $0 < $1 }) {
                undefined.append("\(civil.month ?? 0)/\(civil.day ?? 0) out of order")
            }
        }
        #expect(undefined.isEmpty, "\(undefined.prefix(5))")
    }

    /// The sun's declination in degrees at an instant, from the Astronomical Almanac's low-precision formulae (about
    /// 0.01° from 1950 to 2050), so the sweep below does not lean on Adhan's own astronomy.
    static func declination(at instant: Date) -> Double {
        let days = instant.timeIntervalSince1970 / 86_400 - 10_957.5 // since J2000.0, 2000-01-01 12:00
        let radians = Double.pi / 180
        let meanAnomaly = (357.528 + 0.985_600_3 * days) * radians
        let longitude = 280.460 + 0.985_647_4 * days + 1.915 * sin(meanAnomaly) + 0.020 * sin(2 * meanAnomaly)
        let obliquity = 23.439 - 0.000_000_4 * days
        return asin(sin(obliquity * radians) * sin(longitude * radians)) / radians
    }

    /// Whether the sun rises and sets on the day of `noon`, by its highest and lowest altitude against the horizon
    /// (-0.833°: refraction and the sun's radius) with `margin` degrees to spare: nil when it is too close to call.
    static func risesAndSets(latitude: Double, noon: Date, margin: Double = 0.35) -> Bool? {
        let declination = declination(at: noon)
        let highest = 90 - abs(latitude - declination)
        let lowest = abs(latitude + declination) - 90
        let horizon = -0.833
        if highest > horizon + margin && lowest < horizon - margin { return true }
        if highest < horizon - margin || lowest > horizon + margin { return false }
        return nil
    }

    /// Whether the sun's centre is above the horizon at the noon of `noon`'s day, so that an object casts a noon
    /// shadow for ʿAsr's shadow rule to add to (`AsrSolver`), with `margin` degrees to spare: nil when too close to
    /// call.
    static func castsANoonShadow(latitude: Double, noon: Date, margin: Double = 0.1) -> Bool? {
        let highest = 90 - abs(latitude - declination(at: noon))
        if highest > margin { return true }
        if highest < -margin { return false }
        return nil
    }

    /// Days the sun check on sunrise and Maghrib refuses in the sweep below although the sun rises and sets and casts a
    /// noon shadow (`AdhanHorizonTests`, 8 Dec 2026): on each, Adhan's Maghrib is more than a minute before the sun
    /// sets (68 to 217 s, by NOAA's equations), with the sun moving so slowly there that it is still less than 0.02°
    /// below the line two minutes after it. Before the check these days were shown.
    static let refusedBySunCheck: [Double: [String]] = [
        66: [], 67: ["7/13"], 68: ["5/23", "7/19", "7/20"], 69: ["7/24", "7/25"], 70: ["5/13", "7/29", "7/30"],
    ]

    /// Beyond about 66.5°, around midwinter, the sun's edge, lifted by refraction, can clear the horizon while its
    /// centre stays below it all day: Adhan has a sunrise and a sunset, but there is no noon shadow, so ʿAsr's shadow
    /// rule has nothing to add to and the day is refused (H-36, 7 Dec 2026). Before ʿAsr was solved against the sun,
    /// Adhan gave those days an ʿAsr, almost always at or before Zuhr, so the domain refused them already. A day whose
    /// Maghrib Adhan put early is refused too (`refusedBySunCheck`).
    @Test("From 66° to 70° every day with a sunrise, a sunset and a noon shadow is defined; the others are not",
          arguments: [66.0, 67.0, 68.0, 69.0, 70.0])
    func sweepAboveTheArcticCircle(latitude: Double) throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        var undefinedMonths = Set<Int>()
        var wrong: [String] = []
        var refusedBySunCheck: [String] = []
        var judged = 0
        for offset in 0..<365 {
            let date = try #require(utc.date(byAdding: .day, value: offset, to: start))
            let civil = utc.dateComponents([.year, .month, .day], from: date)
            let day = calculator.day(
                on: civil, latitude: latitude, longitude: -68.5170, timeZone: Self.iqaluitZone, method: .isna
            )
            if day == nil {
                undefinedMonths.insert(civil.month ?? 0)
            }
            // The sun's own answer at local noon (68.517°W: 16:34 UTC), today and tomorrow: Adhan needs today's
            // sunrise and sunset and tomorrow's sunrise, so it has times exactly when both days have them.
            let noon = date.addingTimeInterval((12 + 68.5170 / 15) * 3_600)
            let label = "\(civil.month ?? 0)/\(civil.day ?? 0)"
            switch (Self.risesAndSets(latitude: latitude, noon: noon),
                    Self.risesAndSets(latitude: latitude, noon: noon.addingTimeInterval(86_400)),
                    Self.castsANoonShadow(latitude: latitude, noon: noon)) {
            case (true?, true?, true?):
                judged += 1
                if day == nil, try maghribEarly(civil, latitude: latitude) {
                    refusedBySunCheck.append(label)
                } else if day == nil {
                    wrong.append("\(label): the sun rises and sets and casts a noon shadow, but no times")
                }
            case (false?, _, _), (true?, false?, _), (_, _, false?):
                judged += 1
                if day != nil { wrong.append("\(label): no sunrise, no sunset or no noon shadow, but times") }
            default:
                break
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count) days, first: \(wrong.prefix(3))")
        #expect(refusedBySunCheck == Self.refusedBySunCheck[latitude], "\(refusedBySunCheck)")
        // Only days too close to call are left out: at 66° about three weeks either side of midsummer, fewer above.
        #expect(judged >= 300, "\(judged) days judged")
        // The sun rises and sets every day from February to April and August to October.
        #expect(undefinedMonths.isDisjoint(with: [2, 3, 4, 8, 9, 10]), "\(undefinedMonths.sorted())")
        // Midsummer has no sunset at 66° and above, so there is no Maghrib to work from: nothing is invented.
        #expect(undefinedMonths.contains(6))
    }

    /// Whether the sun check refused the day at the sweep's meridian because Adhan's Maghrib is more than a minute
    /// before the sun sets, by the tests' sun.
    func maghribEarly(_ date: DateComponents, latitude: Double) throws -> Bool {
        let longitude = -68.5170
        let request = try #require(AdhanPrayerCalculator.Request(
            date: date, latitude: latitude, longitude: longitude, timeZone: Self.iqaluitZone, method: .isna
        ))
        guard let adhan = AdhanPrayerCalculator.adhanRun(request),
              !AdhanPrayerCalculator.risesAndSetsWithTheSun(adhan, request),
              let sunset = SolarOracle.crossing(
                  from: adhan.maghrib, angle: 50.0 / 60, latitude: latitude, longitude: longitude, forward: true
              )
        else { return false }
        return sunset.timeIntervalSince(adhan.maghrib) > 60
    }

    func noteCounts(latitude: Double, month: Int, days: ClosedRange<Int>) throws -> (fajr: Int, isha: Int) {
        var fajr = 0
        var isha = 0
        for dayOfMonth in days {
            let civil = DateComponents(year: 2027, month: month, day: dayOfMonth)
            let day = try #require(calculator.day(
                on: civil, latitude: latitude, longitude: -68.5170, timeZone: Self.iqaluitZone, method: .isna
            ))
            fajr += day.highLatitude?.fajr == true ? 1 : 0
            isha += day.highLatitude?.isha == true ? 1 : 0
        }
        return (fajr, isha)
    }

    @Test("The note is never raised in Toronto, where the sun always gets 15° below the horizon")
    func torontoNeverNoted() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        for offset in 0..<365 {
            let date = try #require(utc.date(byAdding: .day, value: offset, to: start))
            let civil = utc.dateComponents([.year, .month, .day], from: date)
            let day = try #require(calculator.day(
                on: civil, latitude: 43.6532, longitude: -79.3832, timeZone: Self.torontoZone, method: .isna
            ))
            #expect(day.highLatitude == nil, "\(civil)")
        }
    }

    @Test("At 60°N every June day is noted for both Fajr and ʿIshaʾ (the sun stays within 6.6° of the horizon)")
    func sixtyNorthInJune() throws {
        let counts = try noteCounts(latitude: 60, month: 6, days: 1...30)
        #expect(counts.fajr == 30)
        #expect(counts.isha == 30)
    }

    @Test("Polar day and polar night give no times at all at 70°", arguments: [
        DateComponents(year: 2027, month: 6, day: 21),
        DateComponents(year: 2027, month: 12, day: 21),
    ])
    func polarDayAndNight(date: DateComponents) {
        #expect(calculator.day(
            on: date, latitude: 70, longitude: -68.5170, timeZone: Self.iqaluitZone, method: .isna
        ) == nil)
    }
}
