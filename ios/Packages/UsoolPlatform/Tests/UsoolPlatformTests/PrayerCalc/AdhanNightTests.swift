import Foundation
import Testing
@testable import UsoolPlatform

/// Night by night through a year, in both hemispheres (PR-8): every day has times, in order, and each night's
/// ʿIshaʾ begins before the next morning's Fajr.
@Suite("Adhan Swift night by night, north and south")
struct AdhanNightTests {
    let calculator = AdhanPrayerCalculator()
    static let puntaArenas = (
        latitude: -53.1638, longitude: -70.9171, zone: TimeZone(identifier: "America/Punta_Arenas")!
    )
    static let iqaluit = (latitude: 63.7467, longitude: -68.5170, zone: TimeZone(identifier: "America/Iqaluit")!)

    /// Problems with the nights of 2027 at a place, labelled by the morning's date: a day with no times, a day out of
    /// order, or a night whose ʿIshaʾ is at or after the next Fajr. Runs to 1 Jan 2028 so the last night counts.
    func nightProblems(
        latitude: Double, longitude: Double, zone: TimeZone, method: AdhanPrayerCalculator.Method
    ) throws -> [String] {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let start = try #require(utc.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        var problems: [String] = []
        var previous: AdhanPrayerCalculator.Day?
        for offset in 0...365 {
            let instant = start.addingTimeInterval(Double(offset) * 86_400)
            let civil = utc.dateComponents([.year, .month, .day], from: instant)
            let label = "\(civil.month ?? 0)/\(civil.day ?? 0)"
            guard let day = calculator.day(
                on: civil, latitude: latitude, longitude: longitude, timeZone: zone, method: method
            ) else {
                problems.append("\(label) no times")
                previous = nil
                continue
            }
            let order = [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi, day.maghrib, day.isha]
            if !zip(order, order.dropFirst()).allSatisfy({ $0 < $1 }) {
                problems.append("\(label) out of order")
            }
            if let previous, previous.isha >= day.fajr {
                problems.append("\(label) ʿIshaʾ at or after Fajr")
            }
            previous = day
        }
        return problems
    }

    /// Days Adhan gives out of order in the sweeps below, recorded rather than left out (reported for H-04). On the
    /// first morning the sun gets 15° below the horizon at 55°S, Adhan's angle solution puts ʿIshaʾ at 21:57, before
    /// Maghrib at 22:05, under either rule. The domain refuses a day out of order, so that date shows no times.
    static let knownOutOfOrder = ["-55.0 isna": ["1/21 out of order"]]

    @Test("PR-8 40° to 65° south: every day of 2027 has times in order and each ʿIshaʾ is before the next Fajr",
          arguments: [-40.0, -44, -46, -48, -48.5, -49, -50, -52, -53.1638, -54, -55, -56, -58, -60, -62, -64, -65],
          AdhanPrayerCalculator.Method.allCases)
    func southernNights(latitude: Double, method: AdhanPrayerCalculator.Method) throws {
        let problems = try nightProblems(
            latitude: latitude, longitude: Self.puntaArenas.longitude, zone: Self.puntaArenas.zone, method: method
        )
        #expect(problems == Self.knownOutOfOrder["\(latitude) \(method)"] ?? [], "\(problems.prefix(3))")
    }

    @Test("PR-8 48° to 65° north: every day of 2027 has times in order and each ʿIshaʾ is before the next Fajr",
          arguments: [48.0, 48.5, 49, 50, 51, 52, 53, 54, 55, 57, 59, 61, 63, 64, 65],
          AdhanPrayerCalculator.Method.allCases)
    func northernNights(latitude: Double, method: AdhanPrayerCalculator.Method) throws {
        let problems = try nightProblems(
            latitude: latitude, longitude: Self.iqaluit.longitude, zone: Self.iqaluit.zone, method: method
        )
        #expect(problems.isEmpty, "\(problems.count) days, first: \(problems.prefix(3))")
    }

    @Test("PR-8 the rule goes by distance from the equator: a seventh of the night at 53°S in January and 53°N in July")
    func southUsesTheSeventh() throws {
        let south = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 1, day: 2), latitude: Self.puntaArenas.latitude,
            longitude: Self.puntaArenas.longitude, timeZone: Self.puntaArenas.zone, method: .isna
        ))
        let north = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 7, day: 2), latitude: -Self.puntaArenas.latitude,
            longitude: Self.iqaluit.longitude, timeZone: Self.iqaluit.zone, method: .isna
        ))
        // The sun gets no lower than about 14° below the horizon there, short of ISNA's 15°, so both are the rule's.
        #expect(south.highLatitude == .init(rule: .seventhOfTheNight, fajr: true, isha: true))
        #expect(north.highLatitude == .init(rule: .seventhOfTheNight, fajr: true, isha: true))
    }

    // Mirror of "Below 48° the rule is the middle of the night" (47.5°N in June): the sun gets no lower than about
    // 19.1° below the horizon at the December solstice, short of the Egyptian method's 19.5° Fajr angle.
    @Test("Short of 48° south the rule is the middle of the night, and it can still apply (Egyptian, 47.5°S, December)")
    func middleOfTheNightSouthOf48() throws {
        let day = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 12, day: 21), latitude: -47.5, longitude: -72.0,
            timeZone: TimeZone(identifier: "America/Santiago")!, method: .egyptian
        ))
        #expect(day.highLatitude == .init(rule: .middleOfTheNight, fajr: true, isha: false))
    }

    // Recorded for Josh (H-04), not tuned. Umm al-Qura sets ʿIshaʾ 90 min after Maghrib and no high-latitude rule
    // bounds an interval, so where the summer night is shorter than that, ʿIshaʾ falls at or after the next Fajr:
    // from 65.2° north or south in 2027, and on 26 nights at 65.7°N (9 June to 4 July), some of them after the next
    // sunrise too. The four angle methods have no such night anywhere from 65° south to 65° north (above).
    // Separately, at 65.7°N every method has a few mid-December days whose ʿAsr is not after Zuhr (the noon sun is
    // about 1° up); the domain refuses a day out of order, so those dates show no times rather than wrong ones.
    @Test("PR-8 known gap (H-04): Umm al-Qura's ʿIshaʾ is at or after the next Fajr on 26 nights at 65.7°N in 2027")
    func ummAlQuraShortSummerNights() throws {
        let crossings = try nightProblems(
            latitude: 65.7, longitude: Self.iqaluit.longitude, zone: Self.iqaluit.zone, method: .ummAlQura
        ).filter { $0.hasSuffix("ʿIshaʾ at or after Fajr") }
        #expect(crossings.count == 26, "\(crossings)")
        #expect(crossings.first == "6/9 ʿIshaʾ at or after Fajr")
        #expect(crossings.last == "7/4 ʿIshaʾ at or after Fajr")
        let solstice = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 6, day: 20), latitude: 65.7, longitude: Self.iqaluit.longitude,
            timeZone: Self.iqaluit.zone, method: .ummAlQura
        ))
        let morning = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 6, day: 21), latitude: 65.7, longitude: Self.iqaluit.longitude,
            timeZone: Self.iqaluit.zone, method: .ummAlQura
        ))
        #expect(solstice.isha.timeIntervalSince(solstice.maghrib) == 90 * 60)
        #expect(solstice.isha > morning.sunrise)
        let below = try nightProblems(
            latitude: 65.1, longitude: Self.iqaluit.longitude, zone: Self.iqaluit.zone, method: .ummAlQura
        )
        #expect(below.isEmpty, "\(below.prefix(3))")
    }
}
