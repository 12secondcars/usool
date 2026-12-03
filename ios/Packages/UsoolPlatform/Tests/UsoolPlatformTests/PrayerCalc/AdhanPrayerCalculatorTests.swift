import Foundation
import Testing
@testable import UsoolPlatform

/// Reads an instant as the prototype does ("6:04 AM") in a fixed zone.
func clockText(_ instant: Date, zone: String) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: zone)!
    formatter.dateFormat = "h:mm a"
    return formatter.string(from: instant)
}

/// Minutes from midnight of an "h:mm a" reading, for tolerance checks.
func minutesOfDay(_ reading: String) -> Int {
    let parts = reading.split(whereSeparator: { $0 == ":" || $0 == " " })
    let hour = Int(parts[0])! % 12 + (parts[2] == "PM" ? 12 : 0)
    return hour * 60 + Int(parts[1])!
}

@Suite("Adhan Swift on the device")
struct AdhanPrayerCalculatorTests {
    let calculator = AdhanPrayerCalculator()
    /// Toronto as in content/fixtures/toronto-2026-11-29.yaml: (43.6532, -79.3832), ISNA.
    let torontoDay = DateComponents(year: 2026, month: 11, day: 29)

    func toronto(_ method: AdhanPrayerCalculator.Method = .isna) throws -> AdhanPrayerCalculator.Day {
        try #require(calculator.day(on: torontoDay, latitude: 43.6532, longitude: -79.3832, method: method))
    }

    struct Reading: Sendable, CustomTestStringConvertible {
        let prayer: String
        let prototype: String
        let time: @Sendable (AdhanPrayerCalculator.Day) -> Date
        var testDescription: String { "\(prayer) \(prototype)" }
    }

    /// The prototype's Toronto 2026-11-29 snapshot (islamicapi.com, ISNA): the expected values, never edited.
    static let prototype: [Reading] = [
        Reading(prayer: "Fajr", prototype: "6:04 AM") { $0.fajr },
        Reading(prayer: "Sunrise", prototype: "7:29 AM") { $0.sunrise },
        Reading(prayer: "Zuhr", prototype: "12:06 PM") { $0.zuhr },
        Reading(prayer: "ʿAsr", prototype: "2:24 PM") { $0.asr },
        Reading(prayer: "Hanafi ʿAsr", prototype: "3:01 PM") { $0.asrHanafi },
        Reading(prayer: "Maghrib", prototype: "4:43 PM") { $0.maghrib },
        Reading(prayer: "ʿIshaʾ", prototype: "6:08 PM") { $0.isha },
    ]

    @Test("Toronto 2026-11-29, ISNA: every device time is within ±2 min of the prototype (QA §4.5 parity)",
          arguments: prototype)
    func torontoWithinParity(_ reading: Reading) throws {
        let device = clockText(reading.time(try toronto()), zone: "America/Toronto")
        #expect(abs(minutesOfDay(device) - minutesOfDay(reading.prototype)) <= 2, "device \(device)")
    }

    @Test("Toronto 2026-11-29, ISNA: Fajr 6:04, sunrise 7:29, Maghrib 4:43 and ʿIshaʾ 6:08 match exactly")
    func torontoExactWhereAdhanAgrees() throws {
        let day = try toronto()
        #expect(clockText(day.fajr, zone: "America/Toronto") == "6:04 AM")
        #expect(clockText(day.sunrise, zone: "America/Toronto") == "7:29 AM")
        #expect(clockText(day.maghrib, zone: "America/Toronto") == "4:43 PM")
        #expect(clockText(day.isha, zone: "America/Toronto") == "6:08 PM")
    }

    // Reported to the orchestrator, not tuned: Adhan's ISNA preset adds 1 min to Zuhr (transit 12:05:53 +1 min
    // rounds to 12:07), and its ʿAsr times (2:22:55 and 2:59:58) round one minute earlier than the API's.
    // If this test starts failing, the device and the API have moved; recheck parity (G1-07) before editing.
    @Test("Toronto 2026-11-29, ISNA: Zuhr, ʿAsr and Hanafi ʿAsr are one minute off the prototype (known gap)")
    func torontoKnownOneMinuteGap() throws {
        let day = try toronto()
        let gaps = [
            (clockText(day.zuhr, zone: "America/Toronto"), "12:06 PM"),
            (clockText(day.asr, zone: "America/Toronto"), "2:24 PM"),
            (clockText(day.asrHanafi, zone: "America/Toronto"), "3:01 PM"),
        ].map { device, prototype in minutesOfDay(device) - minutesOfDay(prototype) }
        #expect(gaps == [1, -1, -1])
    }

    @Test("Each of the five methods gives an ordered day in Toronto", arguments: AdhanPrayerCalculator.Method.allCases)
    func everyMethodWorks(method: AdhanPrayerCalculator.Method) throws {
        let day = try toronto(method)
        let order = [day.fajr, day.sunrise, day.zuhr, day.asr, day.asrHanafi, day.maghrib, day.isha]
        #expect(zip(order, order.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test("Methods keep islamicapi.com's numbers")
    func methodNumbers() {
        #expect(AdhanPrayerCalculator.Method.allCases.map(\.rawValue) == [1, 2, 3, 4, 5])
    }

    @Test("A date without year, month and day gives nothing")
    func incompleteDate() {
        let noYear = DateComponents(month: 11, day: 29)
        #expect(calculator.day(on: noYear, latitude: 43.6532, longitude: -79.3832, method: .isna) == nil)
    }
}
