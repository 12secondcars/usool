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
    static let torontoZone = TimeZone(identifier: "America/Toronto")!

    func toronto(_ method: AdhanPrayerCalculator.Method = .isna) throws -> AdhanPrayerCalculator.Day {
        try #require(calculator.day(
            on: torontoDay, latitude: 43.6532, longitude: -79.3832, timeZone: Self.torontoZone, method: method
        ))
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

    // Recorded for Josh (H-30), not tuned. Zuhr: Adhan's ISNA preset adds one minute to solar noon
    // (`PrayerAdjustments(dhuhr: 1)` in Vendor/Adhan/Models/CalculationMethod.swift), so the transit at 12:05:53
    // becomes 12:06:53 and reads 12:07. ʿAsr is no longer Adhan's (`AsrSolver`, H-36, 7 Dec 2026): the shadow rule
    // solved against the sun gives ʿAsr at 2:23:35.7, which reads 2:24 as the prototype does (Adhan's one-step ʿAsr,
    // 2:22:55, read 2:23), and Hanafi ʿAsr at 3:00:18.5, which reads 3:00 against the prototype's 3:01 (Adhan's,
    // 2:59:58, read 3:00 too). The nearest minute to the sun's Hanafi ʿAsr is 3:00, so that gap comes from the API's
    // own calculation (H-08). If this test starts failing, the device and the API have moved; recheck parity (G1-07).
    @Test("Toronto 2026-11-29, ISNA: Zuhr and Hanafi ʿAsr are one minute off the prototype, ʿAsr matches (known gap)")
    func torontoKnownOneMinuteGap() throws {
        let day = try toronto()
        let gaps = [
            (clockText(day.zuhr, zone: "America/Toronto"), "12:06 PM"),
            (clockText(day.asr, zone: "America/Toronto"), "2:24 PM"),
            (clockText(day.asrHanafi, zone: "America/Toronto"), "3:01 PM"),
        ].map { device, prototype in minutesOfDay(device) - minutesOfDay(prototype) }
        #expect(gaps == [1, 0, -1])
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

    /// The minutes an Adhan preset adds to each prayer.
    struct PresetMinutes: Decodable, Equatable {
        let fajr: Int
        let sunrise: Int
        let dhuhr: Int
        let asr: Int
        let maghrib: Int
        let isha: Int
    }

    /// What the calculator assumes about each Adhan preset, read from the preset itself through its `Codable` form,
    /// which carries the minutes Adhan adds per prayer (`adjustments`, and the preset's own `methodAdjustments`) and
    /// its rounding.
    struct PresetSettings: Decodable {
        let adjustments: PresetMinutes
        let methodAdjustments: PresetMinutes
        let rounding: String

        init(_ parameters: some Encodable) throws {
            self = try JSONDecoder().decode(Self.self, from: JSONEncoder().encode(parameters))
        }

        /// What the device relies on: no minutes added to ʿAsr (it shows the solved ʿAsr rounded as Adhan rounds,
        /// `AsrSolver`), none to Fajr, sunrise, Maghrib or ʿIshaʾ (`limits` and the sun checks read Adhan's times as
        /// the sun's), and rounding to the nearest minute (`roundedAsAdhan`).
        var problems: [String] {
            var found: [String] = []
            for (name, minutes) in [("adjustments", adjustments), ("methodAdjustments", methodAdjustments)] {
                if minutes.asr != 0 { found.append("\(name) adds \(minutes.asr) min to ʿAsr") }
                if [minutes.fajr, minutes.sunrise, minutes.maghrib, minutes.isha] != [0, 0, 0, 0] {
                    found.append("\(name) adds minutes to Fajr, sunrise, Maghrib or ʿIshaʾ")
                }
            }
            if rounding != "nearest" { found.append("rounds \(rounding)") }
            return found
        }
    }

    @Test("Every method's preset adds no minutes to ʿAsr (nor Fajr, sunrise, Maghrib, ʿIshaʾ) and rounds to the minute",
          arguments: AdhanPrayerCalculator.Method.allCases)
    func presetAssumptions(method: AdhanPrayerCalculator.Method) throws {
        for parameters in [method.adhanParameters, method.parameters] {
            let settings = try PresetSettings(parameters)
            #expect(settings.problems.isEmpty, "\(method): \(settings.problems)")
            #expect(settings.adjustments.dhuhr == 0)
        }
        // The check sees a preset that breaks an assumption.
        var asrMinute = method.adhanParameters
        asrMinute.adjustments.asr = 1
        #expect(try PresetSettings(asrMinute).problems == ["adjustments adds 1 min to ʿAsr"])
        var roundedUp = method.adhanParameters
        roundedUp.rounding = .up
        #expect(try PresetSettings(roundedUp).problems == ["rounds up"])
    }

    @Test("A date without year, month and day gives nothing")
    func incompleteDate() {
        let noYear = DateComponents(month: 11, day: 29)
        #expect(calculator.day(
            on: noYear, latitude: 43.6532, longitude: -79.3832, timeZone: Self.torontoZone, method: .isna
        ) == nil)
    }
}
