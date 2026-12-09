import Foundation
import Testing
@testable import UsoolPlatform

// The parity comparison as Josh restated it on 8 Dec 2026 (HUMAN-PENDING H-36, "Yes, restate it"), in two parts:
// 1. A day the API wrote a whole hour off the wall clock is compared with the API's clock moved by exactly that hour
//    (`ParityWholeHour`), by the rule the app itself uses on such days.
// 2. Every prayer is then within `PrayerParityTests.toleranceMinutes`, except ʿAsr on the cases named in
//    `KnownAPIDifference.table`, where the gap must equal the pinned gap exactly.
// Nothing is skipped and no recorded value is edited: a written API time is only ever moved by exactly 60 minutes.

/// Restates `UsoolDomain.WholeHourShift` (HUMAN-PENDING H-36 (a)) for this suite, which cannot import UsoolDomain
/// (ST-5). These numbers must change together with it: `restatesWholeHourShift` reads that file and fails when they
/// differ.
enum ParityWholeHour {
    /// `WholeHourShift.minimumMinutes` and `maximumMinutes`: an hour, give or take 5 minutes, inclusive.
    static let minimumMinutes = 55
    static let maximumMinutes = 65
    /// `WholeHourShift`'s anchors: the three times that follow from the sun alone, whatever the method.
    static let anchors: [ParityPrayer] = [.sunrise, .zuhr, .maghrib]
    /// How far the API's clock is moved on a whole-hour day, in minutes: exactly an hour.
    static let hourMinutes = 60

    /// +60 when the device's sunrise, Zuhr and Maghrib are each 55 to 65 minutes later than the API's, -60 when each
    /// is that much earlier, and 0 otherwise, including when either side has no time for one of the three.
    static func shift(device: [ParityPrayer: Int], api: [ParityPrayer: Int]) -> Int {
        let gaps = anchors.compactMap { prayer in
            device[prayer].flatMap { mine in api[prayer].map { minuteGap(device: mine, api: $0) } }
        }
        let band = minimumMinutes...maximumMinutes
        guard gaps.count == anchors.count else { return 0 }
        if gaps.allSatisfy({ band.contains($0) }) { return hourMinutes }
        if gaps.allSatisfy({ band.contains(-$0) }) { return -hourMinutes }
        return 0
    }
}

/// A recorded city-day the API wrote a whole hour off, and which way its clock is moved: +60 when the device is an hour
/// later than the API as written, -60 when an hour earlier.
struct WholeHourDay: Hashable, Sendable, CustomStringConvertible {
    let city: String
    let date: String
    let shift: Int

    var description: String { "\(city) \(date) \(signed(shift))" }
}

/// One ʿAsr the API wrote measurably off the sun (H-36), pinned exactly: the recording's city, date and school, and
/// the gap in whole minutes, device minus the API after the whole-hour move.
struct KnownAPIDifference: Hashable, Sendable, CustomTestStringConvertible {
    let city: String
    let date: String
    let school: Int
    let gapMinutes: Int

    var testDescription: String { "\(city) \(date) school \(school), ʿAsr \(signed(gapMinutes)) min" }

    func covers(_ observation: ParityObservation) -> Bool {
        observation.city == city && observation.dateText == date && observation.school == school
    }
}

extension ParityObservation {
    /// The civil date as the recordings write it, "2027-03-14".
    var dateText: String {
        String(format: "%04d-%02d-%02d", date.year ?? 0, date.month ?? 0, date.day ?? 0)
    }
}

/// "+3" or "-6" or "0".
func signed(_ minutes: Int) -> String {
    minutes > 0 ? "+\(minutes)" : "\(minutes)"
}

enum ParityVerdict {
    /// The device's day for the observation's place, date, zone and method.
    static func device(_ observation: ParityObservation) -> AdhanPrayerCalculator.Day? {
        AdhanPrayerCalculator().day(
            on: observation.date, latitude: observation.latitude, longitude: observation.longitude,
            timeZone: observation.zone, method: observation.method
        )
    }

    /// The device's six times as minutes after local midnight on the place's wall clock, ʿAsr by the school's
    /// reckoning (school 2 the Hanafi time, as the API's `school=2`).
    static func clocks(_ day: AdhanPrayerCalculator.Day, school: Int, zone: TimeZone) -> [ParityPrayer: Int] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let instants: [ParityPrayer: Date] = [
            .fajr: day.fajr, .sunrise: day.sunrise, .zuhr: day.zuhr, .asr: school == 2 ? day.asrHanafi : day.asr,
            .maghrib: day.maghrib, .isha: day.isha,
        ]
        return instants.mapValues { instant in
            let clock = calendar.dateComponents([.hour, .minute], from: instant)
            return (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
        }
    }

    /// Every way one observation breaks the restated rule, one line each naming the case and the prayer; empty when
    /// it keeps the rule.
    static func problems(
        _ observation: ParityObservation, device: [ParityPrayer: Int], known: [KnownAPIDifference],
        tolerance: Int = PrayerParityTests.toleranceMinutes
    ) -> [String] {
        let shift = ParityWholeHour.shift(device: device, api: observation.api)
        let entry = known.first { $0.covers(observation) }
        var problems: [String] = []
        // Only the prototype snapshot's Hanafi day lacks times (it has ʿAsr alone); every recording has all six.
        for prayer in ParityPrayer.allCases {
            guard let written = observation.api[prayer], let mine = device[prayer] else { continue }
            let compared = written + shift
            let gap = minuteGap(device: mine, api: compared)
            let moved = shift == 0 ? "" : " moved \(signed(shift)) min to \(clock(compared))"
            let reading = "\(observation.label): \(prayer.rawValue) API \(clock(written))\(moved), "
                + "device \(clock(mine)) (\(signed(gap)) min)"
            let outside = abs(gap) > tolerance
            if prayer != .asr {
                if outside { problems.append("\(reading): outside ±\(tolerance) min") }
            } else if let entry {
                if !outside {
                    problems.append("\(reading): within ±\(tolerance) min, so the table of known API differences' "
                        + "entry (\(signed(entry.gapMinutes)) min) is stale")
                } else if gap != entry.gapMinutes {
                    problems.append(
                        "\(reading): the table of known API differences pins \(signed(entry.gapMinutes)) min"
                    )
                }
            } else if outside {
                problems.append("\(reading): outside ±\(tolerance) min and not in the table of known API differences")
            }
        }
        return problems
    }

    /// "06:00" for any minute count, the day's wrapped round midnight.
    static func clock(_ minutes: Int) -> String {
        APIClock.text((minutes % 1_440 + 1_440) % 1_440)
    }
}
