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

    @Test("PR-8 Iqaluit 2027-06-21: the seventh-of-the-night rule sets Fajr and ʿIshaʾ, and says so")
    func iqaluitMidsummer() throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let day = try #require(calculator.day(
            on: date, latitude: Self.iqaluit.latitude, longitude: Self.iqaluit.longitude, timeZone: Self.iqaluitZone,
            method: .isna
        ))
        let order = order(day)
        #expect(zip(order, order.dropFirst()).allSatisfy { $0 < $1 })
        #expect(day.highLatitude == .init(rule: .seventhOfTheNight, fajr: true, isha: true))

        // The sun never gets 15° below the horizon there in June; the night is sunset to tomorrow's sunrise.
        let tomorrow = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 6, day: 22),
            latitude: Self.iqaluit.latitude, longitude: Self.iqaluit.longitude, timeZone: Self.iqaluitZone,
            method: .isna
        ))
        let seventh = tomorrow.sunrise.timeIntervalSince(day.maghrib) / 7
        #expect(abs(day.sunrise.timeIntervalSince(day.fajr) - seventh) <= 60)
        #expect(abs(day.isha.timeIntervalSince(day.maghrib) - seventh) <= 60)
        #expect(clockText(day.fajr, zone: "America/Iqaluit") == "1:44 AM")
        #expect(clockText(day.isha, zone: "America/Iqaluit") == "11:28 PM")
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
    // Egyptian method's 19.5° Fajr angle, while ʿIshaʾ's 17.5° is still reached.
    @Test("Below 48° the rule is the middle of the night, and it can still apply (Egyptian, 47.5°N in June)")
    func middleOfTheNightBelow48() throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let day = try #require(calculator.day(
            on: date, latitude: 47.5, longitude: 9.7, timeZone: TimeZone(identifier: "Europe/Vienna")!,
            method: .egyptian
        ))
        #expect(day.highLatitude == .init(rule: .middleOfTheNight, fajr: true, isha: false))
    }

    @Test("Umm al-Qura sets ʿIshaʾ 90 min after Maghrib, so only Fajr can be set by the rule")
    func ummAlQuraIshaIsAnInterval() throws {
        let date = DateComponents(year: 2027, month: 6, day: 21)
        let day = try #require(calculator.day(
            on: date, latitude: Self.iqaluit.latitude, longitude: Self.iqaluit.longitude, timeZone: Self.iqaluitZone,
            method: .ummAlQura
        ))
        #expect(day.highLatitude == .init(rule: .seventhOfTheNight, fajr: true, isha: false))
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

    @Test("From 66° to 70° every day with a sunrise and a sunset is defined; polar days and nights are not",
          arguments: [66.0, 67.0, 68.0, 69.0, 70.0])
    func sweepAboveTheArcticCircle(latitude: Double) throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        var undefinedMonths = Set<Int>()
        for offset in 0..<365 {
            let date = try #require(utc.date(byAdding: .day, value: offset, to: start))
            let civil = utc.dateComponents([.year, .month, .day], from: date)
            if calculator.day(
                on: civil, latitude: latitude, longitude: -68.5170, timeZone: Self.iqaluitZone, method: .isna
            ) == nil {
                undefinedMonths.insert(civil.month ?? 0)
            }
        }
        // The sun rises and sets every day from February to April and August to October.
        #expect(undefinedMonths.isDisjoint(with: [2, 3, 4, 8, 9, 10]), "\(undefinedMonths.sorted())")
        // Midsummer has no sunset at 66° and above, so there is no Maghrib to work from: nothing is invented.
        #expect(undefinedMonths.contains(6))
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
