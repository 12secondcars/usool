import Foundation
import Testing
@testable import UsoolPlatform

@Suite("Adhan Swift across daylight saving and a move")
struct AdhanDaylightSavingTests {
    let calculator = AdhanPrayerCalculator()
    static let toronto = TimeZone(identifier: "America/Toronto")!

    func days(from start: DateComponents, count: Int, latitude: Double, longitude: Double) throws
        -> [AdhanPrayerCalculator.Day] {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let first = try #require(utc.date(from: start))
        return try (0..<count).map { offset in
            let date = try #require(utc.date(byAdding: .day, value: offset, to: first))
            let civil = utc.dateComponents([.year, .month, .day], from: date)
            return try #require(calculator.day(
                on: civil, latitude: latitude, longitude: longitude, timeZone: Self.toronto, method: .isna
            ))
        }
    }

    @Test("PR-5 Toronto 2027: each prayer's instant moves by about a day across both DST changes", arguments: [
        DateComponents(year: 2027, month: 3, day: 11),
        DateComponents(year: 2027, month: 11, day: 4),
    ])
    func continuousAcrossDST(start: DateComponents) throws {
        let days = try days(from: start, count: 7, latitude: 43.6532, longitude: -79.3832)
        let paths: [KeyPath<AdhanPrayerCalculator.Day, Date>] = [
            \.fajr, \.sunrise, \.zuhr, \.asr, \.asrHanafi, \.maghrib, \.isha,
        ]
        for (before, after) in zip(days, days.dropFirst()) {
            for path in paths {
                let gap = after[keyPath: path].timeIntervalSince(before[keyPath: path])
                #expect(abs(gap - 86_400) <= 3 * 60, "\(path): \(gap / 3_600) h")
            }
        }
        // And the local clocks do jump: Zuhr reads 12:28 PM on 13 Mar and 1:28 PM on 14 Mar.
        if start.month == 3 {
            #expect(clockText(days[2].zuhr, zone: "America/Toronto") == "12:28 PM")
            #expect(clockText(days[3].zuhr, zone: "America/Toronto") == "1:28 PM")
        }
    }

    @Test("PR-7 a move to Vancouver recomputes from Vancouver's coordinates, not Toronto's")
    func movingRecomputes() throws {
        let date = DateComponents(year: 2026, month: 11, day: 29)
        let toronto = try #require(calculator.day(
            on: date, latitude: 43.6532, longitude: -79.3832, timeZone: Self.toronto, method: .isna
        ))
        let vancouver = try #require(calculator.day(
            on: date, latitude: 49.2827, longitude: -123.1207,
            timeZone: TimeZone(identifier: "America/Vancouver")!, method: .isna
        ))
        // Solar noon is about 2 h 55 min later in Vancouver (43.7° of longitude at 4 min a degree).
        let noonShift = vancouver.zuhr.timeIntervalSince(toronto.zuhr) / 60
        #expect(abs(noonShift - 175) <= 2)
        #expect(vancouver.fajr != toronto.fajr)
        #expect(vancouver.maghrib != toronto.maghrib)
    }
}
