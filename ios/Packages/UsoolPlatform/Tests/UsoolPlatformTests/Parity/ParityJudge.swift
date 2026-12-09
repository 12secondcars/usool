import Foundation
@testable import UsoolPlatform

/// Whether an entry in `KnownAPIDifference.table` belongs there: the case is recorded, and the tests' own sun
/// (`SolarOracle`, NOAA's equations, sharing no code with the device's `SunAltitude`) puts the shadow rule's ʿAsr
/// within `deviceWithinSeconds` of the device's shown time and more than `apiBeyondSeconds` from the API's, after the
/// whole-hour move, with the API the farther of the two. The rule is the one `AsrSolver` documents: the sun's altitude
/// at solar noon, then the instant its geometric centre (no refraction) is down to arccot(n + cot(noon altitude)),
/// n = 1 for school 1 and 2 for school 2. Which school's reckoning to follow is not the tests' to judge.
enum ParityJudge {
    /// The device's ʿAsr is rounded to its minute (up to 30 s) and solved on its own sun, up to about 4 s from the
    /// judge's (`AdhanAsrTests.judgeSlack`).
    static let deviceWithinSeconds: TimeInterval = 35
    /// More than a whole minute: farther than rounding the API's clock to its minute could put it, either way.
    static let apiBeyondSeconds: TimeInterval = 60

    /// One case's ʿAsr against the judge's: the sun's instant, and the device's and the API's distance from it in
    /// seconds, positive when later.
    struct Reading {
        let sun: Date
        let device: TimeInterval
        let api: TimeInterval
        let text: String
    }

    /// The case's ʿAsr read against the sun, or why it cannot be.
    static func read(_ observation: ParityObservation) -> Result<Reading, Refusal> {
        guard let day = ParityVerdict.device(observation) else { return .failure(Refusal("the device gave no times")) }
        let device = ParityVerdict.clocks(day, school: observation.school, zone: observation.zone)
        let shift = ParityWholeHour.shift(device: device, api: observation.api)
        let noon = SolarOracle.noon(near: day.zuhr, latitude: observation.latitude, longitude: observation.longitude)
        guard let written = observation.api[.asr], (0..<1_440).contains(written + shift),
              let sun = SolarOracle.asr(
                  factor: Double(observation.school), noon: noon, latitude: observation.latitude,
                  longitude: observation.longitude
              ) else { return .failure(Refusal("no API ʿAsr on this day's clock, or the judge found no ʿAsr")) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = observation.zone
        var clock = observation.date
        (clock.hour, clock.minute) = ((written + shift) / 60, (written + shift) % 60)
        guard let api = calendar.date(from: clock) else { return .failure(Refusal("the API's clock is not a time")) }
        let shown = observation.school == 2 ? day.asrHanafi : day.asr
        let reading = Reading(
            sun: sun, device: shown.timeIntervalSince(sun), api: api.timeIntervalSince(sun),
            text: "sun's ʿAsr \(Self.text(sun, calendar)), device \(Self.text(shown, calendar)) "
                + "(\(Self.seconds(shown.timeIntervalSince(sun)))), API \(Self.text(api, calendar)) after the move "
                + "(\(Self.seconds(api.timeIntervalSince(sun))))"
        )
        return .success(reading)
    }

    /// Every reason `entry` does not belong in the table; empty when it does.
    static func problems(_ entry: KnownAPIDifference, recordings: [ParityObservation]) -> [String] {
        let name = entry.testDescription
        let found = recordings.filter(entry.covers)
        guard found.count == 1, let observation = found.first else {
            return found.isEmpty ? ["\(name): not in the recordings"] : ["\(name): \(found.count) recordings"]
        }
        let reading: Reading
        switch read(observation) {
        case let .success(read): reading = read
        case let .failure(refusal): return ["\(name): \(refusal.text)"]
        }
        var problems: [String] = []
        if abs(reading.device) > deviceWithinSeconds {
            problems.append("\(name): the device's ʿAsr is not within \(Int(deviceWithinSeconds)) s of the sun's; "
                + reading.text)
        }
        if abs(reading.api) <= apiBeyondSeconds {
            problems.append("\(name): the API's ʿAsr is not more than \(Int(apiBeyondSeconds)) s from the sun's; "
                + reading.text)
        }
        if abs(reading.api) <= abs(reading.device) {
            problems.append("\(name): the API's ʿAsr is not farther from the sun's than the device's; " + reading.text)
        }
        return problems
    }

    struct Refusal: Error {
        let text: String
        init(_ text: String) { self.text = text }
    }

    static func text(_ instant: Date, _ calendar: Calendar) -> String {
        let clock = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: instant)
        let seconds = Double(clock.second ?? 0) + Double(clock.nanosecond ?? 0) / 1e9
        return String(format: "%02d:%02d:%04.1f", clock.hour ?? 0, clock.minute ?? 0, seconds)
    }

    static func seconds(_ interval: TimeInterval) -> String {
        String(format: "%+.1f s", interval)
    }
}
