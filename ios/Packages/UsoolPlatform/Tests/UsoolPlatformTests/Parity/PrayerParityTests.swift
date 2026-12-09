import Foundation
import Testing
@testable import UsoolPlatform

/// G1-07 · Prayer-time parity (QA §4.5, ARCHITECTURE §5.1): Adhan Swift on the device against the API.
///
/// Expected values come only from the files read by `ParityCorpus`: Josh's recordings (H-08) once copied in, and
/// the prototype's Toronto snapshot meanwhile. A city outside tolerance fails here, by name; the fix is never to
/// edit an expected value.
@Suite("G1-07 prayer-time parity")
struct PrayerParityTests {
    /// QA §4.5: device within ±2 minutes of the API for every prayer.
    static let toleranceMinutes = 2

    @Test("G1-07 parity: every prayer from Adhan Swift is within ±2 min of the API, per city, date, method and school",
          arguments: ParityCorpus.cases)
    func parity(_ parityCase: ParityCase) throws {
        let observation: ParityObservation
        switch parityCase {
        case let .unreadable(source, problem):
            Issue.record("\(source): \(problem)")
            return
        case let .observation(read):
            observation = read
        }
        let device = try #require(
            AdhanPrayerCalculator().day(
                on: observation.date, latitude: observation.latitude, longitude: observation.longitude,
                timeZone: observation.zone, method: observation.method
            ),
            "\(observation.label): the device gave no times"
        )
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = observation.zone
        let deviceTimes: [ParityPrayer: Date] = [
            .fajr: device.fajr, .sunrise: device.sunrise, .zuhr: device.zuhr,
            .asr: observation.school == 2 ? device.asrHanafi : device.asr, .maghrib: device.maghrib, .isha: device.isha,
        ]
        #expect(!observation.api.isEmpty)
        for prayer in ParityPrayer.allCases {
            guard let api = observation.api[prayer], let instant = deviceTimes[prayer] else { continue }
            let clock = calendar.dateComponents([.hour, .minute], from: instant)
            let deviceMinutes = (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
            let gap = minuteGap(device: deviceMinutes, api: api)
            #expect(
                abs(gap) <= Self.toleranceMinutes,
                """
                \(observation.label): \(prayer.rawValue) API \(APIClock.text(api)), \
                device \(APIClock.text(deviceMinutes)) (\(gap > 0 ? "+" : "")\(gap) min)
                """
            )
        }
    }

    /// Fajr 6:04, Sunrise 7:29, Zuhr 12:06, ʿAsr 2:24, Hanafi ʿAsr 3:01, Maghrib 4:43, ʿIshaʾ 6:08 (QA §4.5).
    @Test("G1-07 the Toronto 2026-11-29 snapshot reads as exactly the prototype's seven times")
    func snapshotIsThePrototype() throws {
        let observations = ParityCorpus.snapshot.compactMap {
            if case let .observation(read) = $0 { read } else { nil }
        }
        let standard = try #require(observations.first { $0.school == 1 })
        let hanafi = try #require(observations.first { $0.school == 2 })
        let prototype: [ParityPrayer: String] = [
            .fajr: "6:04 AM", .sunrise: "7:29 AM", .zuhr: "12:06 PM", .asr: "2:24 PM", .maghrib: "4:43 PM",
            .isha: "6:08 PM",
        ]
        #expect(standard.api == prototype.compactMapValues(APIClock.minutes))
        #expect(hanafi.api == [.asr: APIClock.minutes("3:01 PM")!])
        #expect(standard.method == .isna)
        #expect([standard.latitude, standard.longitude] == [43.6532, -79.3832])
        #expect(standard.date == DateComponents(year: 2026, month: 11, day: 29))
    }

    @Test("G1-07 a recorded Toronto 2026-11-29 ISNA day equals the prototype snapshot exactly")
    func recordingMatchesPrototype() throws {
        let snapshot = ParityCorpus.snapshot.compactMap { if case let .observation(read) = $0 { read } else { nil } }
        let standard = try #require(snapshot.first { $0.school == 1 }).api
        let hanafiAsr = try #require(snapshot.first { $0.school == 2 }?.api[.asr])
        let recorded = ParityCorpus.recordings.compactMap { if case let .observation(read) = $0 { read } else { nil } }
            .filter { $0.city == "Toronto" && $0.date == DateComponents(year: 2026, month: 11, day: 29)
                && $0.method == .isna }
        guard !recorded.isEmpty else {
            Issue.record(
                "0 Toronto 2026-11-29 recordings found (H-08): compared nothing; the exact check waits for them",
                severity: .warning
            )
            return
        }
        for recording in recorded {
            var expected = standard
            if recording.school == 2 { expected[.asr] = hanafiAsr }
            #expect(recording.api == expected, "\(recording.label)")
        }
    }

    @Test("G1-07 recorded fixtures found: the count is shown, and once any exist the QA §4.5 set must be complete")
    func inventory() {
        let found = Set(ParityCorpus.recordingFiles.map(\.lastPathComponent))
        let expected = ParityCorpus.expectedFiles
        guard !found.isEmpty else {
            Issue.record(
                """
                Recorded islamicapi prayer-time fixtures found: 0 of \(expected.count) in \
                \(ParityPaths.recordingsFolder) (H-08). Parity was checked only against the Toronto 2026-11-29 \
                prototype snapshot, not the 21-city set.
                """,
                severity: .warning
            )
            return
        }
        let missing = expected.filter { !found.contains($0) }
        #expect(missing.isEmpty, "\(missing.count) of \(expected.count) recordings missing: \(missing)")
    }
}

// MARK: The table of known API differences

extension PrayerParityTests {
    /// The recordings that were read; the unreadable fail in `parity`.
    static let recorded: [ParityObservation] = ParityCorpus.recordings.compactMap {
        if case let .observation(read) = $0 { read } else { nil }
    }

    /// One test over the whole table, not one per entry, so an empty table is checked rather than reported skipped.
    @Test("G1-07 every known API difference is recorded, and the sun's ʿAsr is the device's to 35 s, not the API's")
    func knownDifferences() {
        for entry in KnownAPIDifference.table {
            for problem in ParityJudge.problems(entry, recordings: Self.recorded) {
                Issue.record("\(problem)")
            }
        }
    }

    @Test("G1-07 the table of known API differences names each case once, with a gap outside ±2 min")
    func tableIsWellFormed() {
        let keys = KnownAPIDifference.table.map { "\($0.city) \($0.date) school \($0.school)" }
        #expect(Set(keys).count == keys.count, "a case is in the table twice: \(keys)")
        for entry in KnownAPIDifference.table {
            #expect(abs(entry.gapMinutes) > Self.toleranceMinutes, "\(entry.testDescription): inside ±2 min")
        }
    }
}

// MARK: The pinned whole-hour days

extension PrayerParityTests {
    @Test("G1-07 the whole-hour days are exactly the 28 pinned city-days, by name and direction, both schools alike")
    func wholeHourDaysPinned() throws {
        var shifts: [String: Set<Int>] = [:]
        var detected: Set<WholeHourDay> = []
        for case let .observation(observation) in ParityCorpus.recordings {
            let day = try #require(ParityVerdict.device(observation), "\(observation.label): the device gave no times")
            let device = ParityVerdict.clocks(day, school: observation.school, zone: observation.zone)
            let shift = ParityWholeHour.shift(device: device, api: observation.api)
            shifts["\(observation.city) \(observation.dateText)", default: []].insert(shift)
            if shift != 0 {
                detected.insert(WholeHourDay(city: observation.city, date: observation.dateText, shift: shift))
            }
        }
        let split = shifts.filter { $0.value.count > 1 }.keys.sorted()
        #expect(split.isEmpty, "the two schools disagree on: \(split)")
        let pinned = Set(ParityWholeHour.pinnedDays)
        #expect(pinned.count == ParityWholeHour.pinnedDays.count, "a city-day is pinned twice")
        #expect(ParityWholeHour.pinnedDays.count == 28)
        let newlyWholeHour = detected.subtracting(pinned).map(\.description).sorted()
        let noLongerWholeHour = pinned.subtracting(detected).map(\.description).sorted()
        #expect(newlyWholeHour.isEmpty, "whole-hour days not pinned: \(newlyWholeHour)")
        #expect(noLongerWholeHour.isEmpty, "pinned but not whole-hour days: \(noLongerWholeHour)")
    }

    /// `ParityWholeHour` restates `UsoolDomain.WholeHourShift`, which this package cannot import (ST-5), so the two are
    /// compared as text: a change to either that is not made to both fails here.
    @Test("G1-07 ParityWholeHour restates UsoolDomain.WholeHourShift: the same band and the same three anchors")
    func restatesWholeHourShift() throws {
        let file = ParityPaths.repoRoot.appendingPathComponent(ParityPaths.wholeHourShiftFile)
        let source = try String(contentsOf: file, encoding: .utf8)
        let minimum = source.firstMatch(of: /static let minimumMinutes = (\d+)/).flatMap { Int($0.1) }
        let maximum = source.firstMatch(of: /static let maximumMinutes = (\d+)/).flatMap { Int($0.1) }
        let anchors = source.firstMatch(of: /let anchors: \[KeyPath<PrayerDay, Date>\] = \[([^\]]*)\]/)
            .map { String($0.1).matches(of: /\\\.(\w+)/).map { String($0.1) } }
        #expect(minimum == ParityWholeHour.minimumMinutes)
        #expect(maximum == ParityWholeHour.maximumMinutes)
        #expect(anchors == ParityWholeHour.anchors.map(\.rawValue))
    }
}

@Suite("G1-07 parity readers")
struct ParityReaderTests {
    @Test("API clocks read the way the API server's to_clock reads them", arguments: [
        ("03:48", 228), ("3:48", 228), ("4:04 AM", 244), ("6:53 PM", 1_133), ("12:05 AM", 5), ("12:30 PM", 750),
        (" 6:04 AM ", 364), ("23:59", 1_439), ("00:00", 0), ("6:04 am", 364),
    ])
    func clocks(_ text: String, _ minutes: Int) {
        #expect(APIClock.minutes(text) == minutes)
    }

    @Test("Anything else is not a clock",
          arguments: ["24:00", "6:60", "13:00 PM", "0:30 AM", "abc", "", "6:4", "6:04 XM"])
    func notClocks(_ text: String) {
        #expect(APIClock.minutes(text) == nil)
    }

    @Test("Gaps are measured the short way round midnight", arguments: [
        (1_439, 1, -2), (1, 1_439, 2), (364, 364, 0), (366, 364, 2), (0, 720, -720), (720, 0, -720),
    ])
    func gaps(_ device: Int, _ api: Int, _ gap: Int) {
        #expect(minuteGap(device: device, api: api) == gap)
    }

    @Test("The expected set is the recorder's: 21 cities, their dates, both schools (258 files), every zone real")
    func expectedSet() {
        #expect(ParityCity.all.count == 21)
        #expect(ParityCorpus.expectedFiles.count == 258)
        #expect(Set(ParityCorpus.expectedFiles).count == 258)
        #expect(ParityCity.all.allSatisfy { TimeZone(identifier: $0.zone) != nil })
        #expect(ParityCorpus.expectedFiles.first
            == "prayer-time__date=2026-11-29__lat=43.65__lon=-79.38__method=2__school=1.json")
    }

    @Test("A recording in the recorder's shape becomes an observation in its city's zone")
    func readsRecording() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("prayer-time__x.json")
        let json = """
        {"request": {"path": "/api/v1/prayer-time/", "params": {"date": "2027-06-21", "lat": "63.75", \
        "lon": "-68.52", "method": "2", "school": "2"}}, "response": {"code": 200, "status": "success", "data": \
        {"times": {"Fajr": "2:01 AM", "Sunrise": "03:10", "Dhuhr": "13:25", "Asr": "18:40", "Maghrib": "23:40", \
        "Isha": "00:49"}}}}
        """
        try Data(json.utf8).write(to: file)
        guard case let .observation(observation) = RecordingReader.read(file) else {
            Issue.record("not read")
            return
        }
        #expect(observation.city == "Iqaluit")
        #expect(observation.zone.identifier == "America/Iqaluit")
        #expect(observation.school == 2 && observation.method == .isna)
        #expect(observation.api == [.fajr: 121, .sunrise: 190, .zuhr: 805, .asr: 1_120, .maghrib: 1_420, .isha: 49])
        #expect(observation.label == "Iqaluit 2027-06-21 ISNA school 2 (recording)")
    }

    /// A recording in the recorder's shape, with one field changed at a time by the tests below.
    static func recording(
        path: String = "/api/v1/prayer-time/", lat: String = "43.65", lon: String = "-79.38", fajr: String = "1:00"
    ) -> String {
        """
        {"request": {"path": "\(path)", "params": {"date": "2027-06-21", "lat": "\(lat)", "lon": "\(lon)", \
        "method": "2", "school": "1"}}, "response": {"data": {"times": {"Fajr": "\(fajr)", "Sunrise": "2:00", \
        "Dhuhr": "3:00", "Asr": "4:00", "Maghrib": "5:00", "Isha": "6:00"}}}}
        """
    }

    func read(_ json: String) throws -> ParityCase {
        let name = "prayer-time__\(UUID().uuidString).json"
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try Data(json.utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        return RecordingReader.read(file)
    }

    @Test("The unchanged recording reads, so the refusals below are not refusing everything")
    func control() throws {
        guard case .observation = try read(Self.recording()) else {
            Issue.record("the control recording was refused")
            return
        }
    }

    @Test("A recording that is not in the recorder's shape, or is for an unknown place, is reported, not skipped",
          arguments: [
              recording(path: "/api/v1/fasting/"), recording(lat: "1.00", lon: "2.00"), recording(fajr: "25:00"),
              "not json",
          ])
    func unreadable(_ json: String) throws {
        guard case .unreadable = try read(json) else {
            Issue.record("read something it should have refused")
            return
        }
    }

    @Test("A snapshot without its times or with two Hanafi times is refused, not guessed", arguments: [
        "prayerTimes:\n  source: nothing here\n",
        "prayerTimes:\n  source: Toronto (43.6532, -79.3832), 2026-11-29, method 2 (ISNA)\n"
            + "  - name: Fajr\n    time: 6:04 AM\n",
        """
        prayerTimes:
          source: Toronto (43.6532, -79.3832), 2026-11-29, method 2 (ISNA)
          - name: Fajr
            time: 6:04 AM
            window: until sunrise (7:29 AM).
          - name: Zuhr
            time: 12:06 PM
          - name: ʿAsr
            time: 2:24 PM
            window: Hanafi 3:01 PM, or Hanafi 3:02 PM
          - name: Maghrib
            time: 4:43 PM
          - name: ʿIshaʾ
            time: 6:08 PM
        """,
    ])
    func snapshotRefusals(_ yaml: String) {
        guard case .failure = SnapshotReader.read(yaml) else {
            Issue.record("read a snapshot it should have refused")
            return
        }
    }
}
