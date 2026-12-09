import Foundation
import Testing
@testable import UsoolPlatform

/// Everything the parity suite reads (QA §4.5, G1-07). Expected values only ever come from these files; nothing
/// here edits, rounds or shifts an API time.
enum ParityPaths {
    static let repoRoot: URL = {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<7 { url.deleteLastPathComponent() }
        return url
    }()

    /// Josh's recordings, copied by `tools/copy_prayer_fixtures` (H-08). Absent until then; nothing else goes here.
    static let recordingsFolder = "ios/Packages/UsoolDomain/Tests/UsoolDomainTests/Fixtures/islamicapi"
    static let snapshotFile = "content/fixtures/toronto-2026-11-29.yaml"
    /// The app's whole-hour rule, which `ParityWholeHour` restates; read as text, never imported (ST-5).
    static let wholeHourShiftFile = "ios/Packages/UsoolDomain/Sources/UsoolDomain/Prayer/WholeHourShift.swift"

    static var recordings: URL { repoRoot.appendingPathComponent(recordingsFolder) }
    static var snapshot: URL { repoRoot.appendingPathComponent(snapshotFile) }
}

enum ParityPrayer: String, CaseIterable, Sendable {
    case fajr, sunrise, zuhr, asr, maghrib, isha
}

/// The API's clock text as minutes after local midnight. Accepts exactly what `api/app/upstream/models.py`
/// `to_clock` accepts: "03:48" or "3:48" (24 hour) and "4:04 AM" or "6:53 PM" (12 hour), spaces around.
enum APIClock {
    static func minutes(_ text: String) -> Int? {
        guard let match = text.wholeMatch(of: /\s*(\d{1,2}):(\d{2})\s*([AaPp][Mm])?\s*/),
              let hour = Int(match.1), let minute = Int(match.2), minute <= 59 else { return nil }
        guard let meridiem = match.3 else { return hour <= 23 ? hour * 60 + minute : nil }
        guard (1...12).contains(hour) else { return nil }
        return (hour % 12 + (meridiem.lowercased() == "pm" ? 12 : 0)) * 60 + minute
    }

    static func text(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}

/// Device minus API, in minutes, the short way round the clock face: in [−720, 720). A time just after midnight
/// and one just before it are 2 minutes apart, not 1,438.
func minuteGap(device: Int, api: Int) -> Int {
    let raw = (device - api) % 1_440
    let positive = raw < 0 ? raw + 1_440 : raw
    return positive >= 720 ? positive - 1_440 : positive
}

enum ParityRegion: Sendable { case northAmerica, europe, elsewhere }

/// The QA §4.5 cities exactly as `api/tests/fixtures/record.py` sends them (2 dp), with each city's time zone:
/// the API's times are local clocks and its response names no zone. Geography only.
struct ParityCity: Sendable {
    let name: String
    let latitude: String
    let longitude: String
    let zone: String
    let region: ParityRegion

    static let all: [ParityCity] = [
        .init(name: "Toronto", latitude: "43.65", longitude: "-79.38", zone: "America/Toronto", region: .northAmerica),
        .init(name: "Montreal", latitude: "45.50", longitude: "-73.57", zone: "America/Toronto", region: .northAmerica),
        .init(name: "Vancouver", latitude: "49.28", longitude: "-123.12", zone: "America/Vancouver",
              region: .northAmerica),
        .init(name: "Edmonton", latitude: "53.55", longitude: "-113.49", zone: "America/Edmonton",
              region: .northAmerica),
        .init(name: "Halifax", latitude: "44.65", longitude: "-63.57", zone: "America/Halifax", region: .northAmerica),
        .init(name: "Iqaluit", latitude: "63.75", longitude: "-68.52", zone: "America/Iqaluit", region: .northAmerica),
        .init(name: "New York", latitude: "40.71", longitude: "-74.01", zone: "America/New_York",
              region: .northAmerica),
        .init(name: "Chicago", latitude: "41.88", longitude: "-87.63", zone: "America/Chicago", region: .northAmerica),
        .init(name: "Houston", latitude: "29.76", longitude: "-95.37", zone: "America/Chicago", region: .northAmerica),
        .init(name: "London", latitude: "51.51", longitude: "-0.13", zone: "Europe/London", region: .europe),
        .init(name: "Birmingham", latitude: "52.49", longitude: "-1.89", zone: "Europe/London", region: .europe),
        .init(name: "Paris", latitude: "48.86", longitude: "2.35", zone: "Europe/Paris", region: .europe),
        .init(name: "Istanbul", latitude: "41.01", longitude: "28.98", zone: "Europe/Istanbul", region: .elsewhere),
        .init(name: "Cairo", latitude: "30.04", longitude: "31.24", zone: "Africa/Cairo", region: .elsewhere),
        .init(name: "Riyadh", latitude: "24.71", longitude: "46.68", zone: "Asia/Riyadh", region: .elsewhere),
        .init(name: "Makkah", latitude: "21.39", longitude: "39.86", zone: "Asia/Riyadh", region: .elsewhere),
        .init(name: "Jakarta", latitude: "-6.21", longitude: "106.85", zone: "Asia/Jakarta", region: .elsewhere),
        .init(name: "Kuala Lumpur", latitude: "3.14", longitude: "101.69", zone: "Asia/Kuala_Lumpur",
              region: .elsewhere),
        .init(name: "Sydney", latitude: "-33.87", longitude: "151.21", zone: "Australia/Sydney", region: .elsewhere),
        .init(name: "Cape Town", latitude: "-33.92", longitude: "18.42", zone: "Africa/Johannesburg",
              region: .elsewhere),
        .init(name: "Lagos", latitude: "6.52", longitude: "3.38", zone: "Africa/Lagos", region: .elsewhere),
    ]

    static func find(latitude: String, longitude: String) -> ParityCity? {
        all.first { $0.latitude == latitude && $0.longitude == longitude }
    }

    /// QA §4.5 dates, as the recorder plans them: the prototype day, the 2027 equinox and solstices, a Ramadan day,
    /// and the 2027 clock changes (North America: 14 Mar, 7 Nov; Europe: 28 Mar, 31 Oct).
    var dates: [String] {
        let base = ["2026-11-29", "2027-03-21", "2027-06-21", "2027-12-21", "2027-02-20"]
        switch region {
        case .northAmerica: return base + ["2027-03-14", "2027-11-07"]
        case .europe: return base + ["2027-03-28", "2027-10-31"]
        case .elsewhere: return base
        }
    }

    /// ISNA (2) for North America, Muslim World League (3) elsewhere (QA §4.5).
    var method: Int { region == .northAmerica ? 2 : 3 }

    /// The file names the recorder writes (`mock_upstream/fixtures.py` `fixture_filename`), both ʿAsr schools.
    var expectedFiles: [String] {
        dates.flatMap { date in
            [1, 2].map { school in
                "prayer-time__date=\(date)__lat=\(latitude)__lon=\(longitude)__method=\(method)__school=\(school).json"
            }
        }
    }
}

/// One day of API times for one place, method and school, ready to compare with the device.
struct ParityObservation: Sendable {
    let label: String
    let city: String
    let latitude: Double
    let longitude: Double
    let date: DateComponents
    let method: AdhanPrayerCalculator.Method
    let school: Int
    let zone: TimeZone
    /// Minutes after local midnight, only for the prayers the source gives.
    let api: [ParityPrayer: Int]
}

enum ParityCase: Sendable, CustomTestStringConvertible {
    case observation(ParityObservation)
    case unreadable(source: String, problem: String)

    var testDescription: String {
        switch self {
        case let .observation(observation): observation.label
        case let .unreadable(source, _): "unreadable: \(source)"
        }
    }
}

enum ParityCorpus {
    /// Recorded prayer-time files, sorted; none while the folder does not exist.
    static let recordingFiles: [URL] = {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: ParityPaths.recordings.path)) ?? []
        return names.filter { $0.hasPrefix("prayer-time__") && $0.hasSuffix(".json") }.sorted()
            .map { ParityPaths.recordings.appendingPathComponent($0) }
    }()

    static let snapshot: [ParityCase] = SnapshotReader.cases()

    static let recordings: [ParityCase] = recordingFiles.map(RecordingReader.read)

    /// Every case: the Toronto snapshot always, plus one per recording found.
    static let cases: [ParityCase] = snapshot + recordings

    static let expectedFiles: [String] = ParityCity.all.flatMap(\.expectedFiles)
}
