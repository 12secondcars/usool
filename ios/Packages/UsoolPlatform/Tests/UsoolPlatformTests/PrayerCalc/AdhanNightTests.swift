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

    // No day in the sweeps below is out of order. The one there was (55°S, ISNA, 21 Jan 2027: Adhan's angle solution
    // put ʿIshaʾ at 21:57, before Maghrib at 22:05, with the sun still above the horizon) now shows the rule's limit,
    // just after midnight (`AdhanAngleGuardTests`, doubt review, 7 Dec 2026).

    /// Nights in the sweeps below whose Umm al-Qura ʿIshaʾ is at or after the next Fajr: the known gap recorded in
    /// `ummAlQuraShortSummerNights`, which with the twilight angle starts at 64.9° north and south.
    static let knownCrossings = [
        "65.0 ummAlQura": crossings(month: 6, days: 15...28),
        "-65.0 ummAlQura": crossings(month: 12, days: 16...28),
    ]

    static func crossings(month: Int, days: ClosedRange<Int>) -> [String] {
        days.map { "\(month)/\($0) ʿIshaʾ at or after Fajr" }
    }

    @Test("PR-8 40° to 65° south: every day of 2027 has times in order and each ʿIshaʾ is before the next Fajr",
          arguments: [-40.0, -44, -46, -48, -48.5, -49, -50, -52, -53.1638, -54, -55, -56, -58, -60, -62, -64, -65],
          AdhanPrayerCalculator.Method.allCases)
    func southernNights(latitude: Double, method: AdhanPrayerCalculator.Method) throws {
        let problems = try nightProblems(
            latitude: latitude, longitude: Self.puntaArenas.longitude, zone: Self.puntaArenas.zone, method: method
        )
        #expect(problems == Self.knownCrossings["\(latitude) \(method)"] ?? [], "\(problems.prefix(3))")
    }

    @Test("PR-8 48° to 65° north: every day of 2027 has times in order and each ʿIshaʾ is before the next Fajr",
          arguments: [48.0, 48.5, 49, 50, 51, 52, 53, 54, 55, 57, 59, 61, 63, 64, 65],
          AdhanPrayerCalculator.Method.allCases)
    func northernNights(latitude: Double, method: AdhanPrayerCalculator.Method) throws {
        let problems = try nightProblems(
            latitude: latitude, longitude: Self.iqaluit.longitude, zone: Self.iqaluit.zone, method: method
        )
        #expect(
            problems == Self.knownCrossings["\(latitude) \(method)"] ?? [],
            "\(problems.count) days, first: \(problems.prefix(3))"
        )
    }

    @Test("PR-8 the rule is the same north and south: the twilight angle at 53°S in January and 53°N in July")
    func sameRuleNorthAndSouth() throws {
        let south = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 1, day: 2), latitude: Self.puntaArenas.latitude,
            longitude: Self.puntaArenas.longitude, timeZone: Self.puntaArenas.zone, method: .isna
        ))
        let north = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 7, day: 2), latitude: -Self.puntaArenas.latitude,
            longitude: Self.iqaluit.longitude, timeZone: Self.iqaluit.zone, method: .isna
        ))
        // The sun gets no lower than about 14° below the horizon there, short of ISNA's 15°, so both are the rule's.
        #expect(south.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: true))
        #expect(north.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: true))
    }

    // Mirror of "Below 48° the rule is the same twilight angle" (47.5°N in June): the sun gets no lower than about
    // 19.1° below the horizon at the December solstice, short of the Egyptian method's 19.5° Fajr angle, and it
    // reaches ʿIshaʾ's 17.5° only after the rule's bound.
    @Test("Short of 48° south the rule is the same twilight angle, and it applies (Egyptian, 47.5°S, December)")
    func twilightAngleSouthOf48() throws {
        let day = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 12, day: 21), latitude: -47.5, longitude: -72.0,
            timeZone: TimeZone(identifier: "America/Santiago")!, method: .egyptian
        ))
        #expect(day.highLatitude == .init(rule: .twilightAngle, fajr: true, isha: true))
    }

    // Recorded for Josh (H-04), not tuned. Umm al-Qura sets ʿIshaʾ 90 min after Maghrib and no high-latitude rule
    // bounds an interval, so where the summer night is short, ʿIshaʾ falls at or after the next Fajr, which the
    // twilight angle puts 18.5/60 of the night before sunrise: from 64.9° north or south in 2027, and at 65.7°N on 16
    // shown nights (7 to 12 June and 28 June to 7 July), some of them after the next sunrise too. Between them, 13 to
    // 26 June, the sun dips at most about 0.2° below the line it sets at, too slowly for the sun check on sunrise and
    // Maghrib to place it within two minutes, so those days are refused (`AdhanHorizonTests`, 8 Dec 2026; before it,
    // 31 such nights were shown). The four angle methods have no such night anywhere from 65° south to 65° north
    // (above).
    // Separately, ʿAsr is solved against the sun (`AsrSolver`), so at 65.7°N it is after Zuhr every day of 2027, as
    // Adhan's one-step ʿAsr was not on a few mid-December days. From about 66.5° the noon sun can be so low that ʿAsr
    // falls at or before Zuhr's minute, or both ʿAsr times in one minute; the domain refuses a day out of order, so
    // those dates show no times rather than wrong ones.
    @Test("PR-8 known gap (H-04): Umm al-Qura's ʿIshaʾ is at or after the next Fajr on 16 nights at 65.7°N in 2027")
    func ummAlQuraShortSummerNights() throws {
        let problems = try nightProblems(
            latitude: 65.7, longitude: Self.iqaluit.longitude, zone: Self.iqaluit.zone, method: .ummAlQura
        )
        let crossings = problems.filter { $0.hasSuffix("ʿIshaʾ at or after Fajr") }
        #expect(crossings.count == 16, "\(crossings)")
        #expect(crossings.first == "6/7 ʿIshaʾ at or after Fajr")
        #expect(crossings.last == "7/7 ʿIshaʾ at or after Fajr")
        #expect(problems.filter { $0.hasSuffix("no times") } == (13...26).map { "6/\($0) no times" })
        let evening = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 6, day: 28), latitude: 65.7, longitude: Self.iqaluit.longitude,
            timeZone: Self.iqaluit.zone, method: .ummAlQura
        ))
        let morning = try #require(calculator.day(
            on: DateComponents(year: 2027, month: 6, day: 29), latitude: 65.7, longitude: Self.iqaluit.longitude,
            timeZone: Self.iqaluit.zone, method: .ummAlQura
        ))
        #expect(evening.isha.timeIntervalSince(evening.maghrib) == 90 * 60)
        #expect(evening.isha > morning.sunrise)
        let below = try nightProblems(
            latitude: 64.8, longitude: Self.iqaluit.longitude, zone: Self.iqaluit.zone, method: .ummAlQura
        )
        #expect(below.isEmpty, "\(below.prefix(3))")
    }
}
