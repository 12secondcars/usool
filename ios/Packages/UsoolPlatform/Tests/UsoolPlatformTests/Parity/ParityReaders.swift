import Foundation
@testable import UsoolPlatform

/// The recorder's file: `{"request": {"path", "params"}, "response": {"data": {"times": {"Fajr", ...}}}}`.
private struct RecordedFile: Decodable {
    let request: RecordedRequest
    let response: RecordedResponse
}

private struct RecordedRequest: Decodable {
    let path: String
    let params: [String: String]
}

private struct RecordedResponse: Decodable {
    let data: RecordedData
}

private struct RecordedData: Decodable {
    let times: RecordedTimes
}

private struct RecordedTimes: Decodable {
    let fajr, sunrise, dhuhr, asr, maghrib, isha: String

    enum CodingKeys: String, CodingKey {
        case fajr = "Fajr", sunrise = "Sunrise", dhuhr = "Dhuhr", asr = "Asr", maghrib = "Maghrib", isha = "Isha"
    }
}

/// Reads one recording written by `api/tests/fixtures/record.py`.
enum RecordingReader {
    static func read(_ file: URL) -> ParityCase {
        let name = file.lastPathComponent
        func unreadable(_ problem: String) -> ParityCase { .unreadable(source: name, problem: problem) }
        guard let data = try? Data(contentsOf: file),
              let recording = try? JSONDecoder().decode(RecordedFile.self, from: data) else {
            return unreadable("not a prayer-time recording in the recorder's shape")
        }
        let params = recording.request.params
        guard recording.request.path == "/api/v1/prayer-time/",
              let lat = params["lat"], let lon = params["lon"], let dateText = params["date"],
              let methodText = params["method"], let schoolText = params["school"] else {
            return unreadable("request path or parameters missing")
        }
        guard let city = ParityCity.find(latitude: lat, longitude: lon),
              let zone = TimeZone(identifier: city.zone) else {
            return unreadable("no city at \(lat),\(lon) in ParityCity.all: add it with its time zone")
        }
        guard let date = civilDate(dateText), let latitude = Double(lat), let longitude = Double(lon),
              let method = Int(methodText).flatMap(AdhanPrayerCalculator.Method.init(rawValue:)),
              let school = Int(schoolText), [1, 2].contains(school) else {
            return unreadable("date, method or school not understood")
        }
        let times = recording.response.data.times
        let clocks: [(ParityPrayer, String)] = [
            (.fajr, times.fajr), (.sunrise, times.sunrise), (.zuhr, times.dhuhr), (.asr, times.asr),
            (.maghrib, times.maghrib), (.isha, times.isha),
        ]
        var api: [ParityPrayer: Int] = [:]
        for (prayer, clock) in clocks {
            guard let minutes = APIClock.minutes(clock) else {
                return unreadable("\(prayer) time \(clock) is not a clock")
            }
            api[prayer] = minutes
        }
        let methodName = method == .isna ? "ISNA" : "method \(method.rawValue)"
        return .observation(ParityObservation(
            label: "\(city.name) \(dateText) \(methodName) school \(school) (recording)",
            city: city.name, latitude: latitude, longitude: longitude, date: date, method: method, school: school,
            zone: zone, api: api
        ))
    }

    static func civilDate(_ text: String) -> DateComponents? {
        guard let match = text.wholeMatch(of: /(\d{4})-(\d{2})-(\d{2})/),
              let year = Int(match.1), let month = Int(match.2), let day = Int(match.3) else { return nil }
        return DateComponents(year: year, month: month, day: day)
    }
}

/// Reads the prototype's Toronto snapshot (`content/fixtures/toronto-2026-11-29.yaml`), the one real API data point
/// in the repo until H-08: where and when it was taken from its `source` line, the five prayer times from
/// `prayers`, sunrise from Fajr's window ("until sunrise (7:29 AM)") and Hanafi ʿAsr from the Hanafi mentions.
/// Anything not found exactly so is reported as unreadable, never guessed.
enum SnapshotReader {
    static func cases() -> [ParityCase] {
        let source = ParityPaths.snapshotFile
        guard let text = try? String(contentsOf: ParityPaths.snapshot, encoding: .utf8) else {
            return [.unreadable(source: source, problem: "file missing")]
        }
        switch read(text) {
        case let .success(observations): return observations.map(ParityCase.observation)
        case let .failure(problem): return [.unreadable(source: source, problem: problem.text)]
        }
    }

    struct Problem: Error {
        let text: String
    }

    static func read(_ text: String) -> Result<[ParityObservation], Problem> {
        let lines = text.split(separator: "\n").map(String.init)
        guard let start = lines.firstIndex(of: "prayerTimes:") else {
            return .failure(Problem(text: "no prayerTimes"))
        }
        let section = lines[(start + 1)...].prefix { $0.hasPrefix(" ") }
        let body = section.joined(separator: "\n")
        let sourceLine = /\((-?\d+\.\d+), (-?\d+\.\d+)\), (\d{4}-\d{2}-\d{2}), method (\d+)/
        guard let origin = body.firstMatch(of: sourceLine),
              let latitude = Double(origin.1), let longitude = Double(origin.2),
              let date = RecordingReader.civilDate(String(origin.3)),
              let method = Int(origin.4).flatMap(AdhanPrayerCalculator.Method.init(rawValue:)),
              let zone = TimeZone(identifier: "America/Toronto"), body.contains("Toronto (") else {
            return .failure(Problem(text: "source line not understood"))
        }
        var standard: [ParityPrayer: Int] = [:]
        var name: String?
        for line in section {
            if let match = line.wholeMatch(of: /\ {2}- name: (.+)/) {
                name = String(match.1).unicodeScalars.filter { $0.isASCII && CharacterSet.letters.contains($0) }
                    .map(String.init).joined().lowercased()
            } else if let match = line.wholeMatch(of: /\ {4}time: (.+)/), let current = name,
                      let prayer = ParityPrayer(rawValue: current), let minutes = APIClock.minutes(String(match.1)) {
                standard[prayer] = minutes
            }
        }
        guard let sunrise = body.firstMatch(of: /until sunrise \((\d{1,2}:\d{2} [AP]M)\)/)
            .flatMap({ APIClock.minutes(String($0.1)) }) else { return .failure(Problem(text: "no sunrise")) }
        standard[.sunrise] = sunrise
        let hanafi = Set(
            body.matches(of: /Hanafi\D*?(\d{1,2}:\d{2} [AP]M)/).compactMap { APIClock.minutes(String($0.1)) }
        )
        guard standard.count == ParityPrayer.allCases.count else {
            return .failure(Problem(text: "found \(standard.keys.map(\.rawValue).sorted()), not all six times"))
        }
        guard hanafi.count == 1, let hanafiAsr = hanafi.first else {
            return .failure(Problem(text: "Hanafi ʿAsr missing or given two ways"))
        }
        func observation(school: Int, api: [ParityPrayer: Int]) -> ParityObservation {
            ParityObservation(
                label: "Toronto 2026-11-29 ISNA school \(school) (prototype snapshot)", city: "Toronto",
                latitude: latitude, longitude: longitude, date: date, method: method, school: school, zone: zone,
                api: api
            )
        }
        return .success([observation(school: 1, api: standard), observation(school: 2, api: [.asr: hanafiAsr])])
    }
}
