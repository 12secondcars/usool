import Foundation
import Testing
@testable import UsoolPlatform

/// The restated parity rule (H-36, Josh, 8 Dec 2026) on made-up clocks, so each of its edges is seen to bite before
/// the recordings are judged by it.
@Suite("G1-07 parity rule, restated 8 Dec 2026 (H-36)")
struct ParityRuleTests {
    /// A plain day as the API writes it, in minutes after midnight: 6:00, 7:30, 12:07, 14:30, 16:43, 18:10.
    static let written: [ParityPrayer: Int] = [
        .fajr: 360, .sunrise: 450, .zuhr: 727, .asr: 870, .maghrib: 1_003, .isha: 1_090,
    ]

    /// The device's clocks: each written time plus its gap, `every` unless `except` gives the prayer another.
    static func device(every: Int = 0, except changes: [ParityPrayer: Int] = [:]) -> [ParityPrayer: Int] {
        written.reduce(into: [:]) { clocks, entry in clocks[entry.key] = entry.value + (changes[entry.key] ?? every) }
    }

    /// The device's clocks with sunrise, Zuhr and Maghrib at `anchors` gaps and the other three at none.
    static func device(anchors: [Int]) -> [ParityPrayer: Int] {
        device(except: Dictionary(uniqueKeysWithValues: zip(ParityWholeHour.anchors, anchors)))
    }

    static func observation(school: Int = 1, api: [ParityPrayer: Int] = written) -> ParityObservation {
        ParityObservation(
            label: "Testville 2027-02-20 ISNA school \(school) (made up)", city: "Testville", latitude: 0,
            longitude: 0, date: DateComponents(year: 2027, month: 2, day: 20), method: .isna, school: school,
            zone: .gmt, api: api
        )
    }

    static let entry = KnownAPIDifference(city: "Testville", date: "2027-02-20", school: 1, gapMinutes: 4)

    func problems(_ device: [ParityPrayer: Int], known: [KnownAPIDifference] = []) -> [String] {
        ParityVerdict.problems(Self.observation(), device: device, known: known)
    }
}

// MARK: Step 1, the whole-hour move

extension ParityRuleTests {
    @Test("Sunrise, Zuhr and Maghrib each 55 to 65 min later, inclusive: the API's clock is moved +60",
          arguments: [[55, 55, 55], [65, 65, 65], [55, 60, 65], [61, 59, 60]])
    func later(_ anchors: [Int]) {
        #expect(ParityWholeHour.shift(device: Self.device(anchors: anchors), api: Self.written) == 60)
    }

    @Test("Each 55 to 65 min earlier, inclusive: the API's clock is moved -60",
          arguments: [[-55, -55, -55], [-65, -65, -65], [-65, -60, -55], [-59, -61, -60]])
    func earlier(_ anchors: [Int]) {
        #expect(ParityWholeHour.shift(device: Self.device(anchors: anchors), api: Self.written) == -60)
    }

    @Test("Otherwise the API's clock is read as written: an anchor outside the band or the other way, or no hour",
          arguments: [
              [54, 60, 60], [60, 66, 60], [60, 60, 54], [-54, -60, -60], [-60, -60, -66], [-60, 60, 60],
              [60, -60, 60], [60, 60, -60], [0, 0, 0], [2, -2, 1], [30, 30, 30], [120, 120, 120], [66, 66, 66],
              [54, 54, 54],
          ])
    func asWritten(_ anchors: [Int]) {
        #expect(ParityWholeHour.shift(device: Self.device(anchors: anchors), api: Self.written) == 0)
    }

    @Test("Fajr, ʿAsr and ʿIshaʾ say nothing about the clock")
    func onlyTheAnchors() {
        let othersAnHourLater = Self.device(every: 60, except: [.sunrise: 0, .zuhr: 0, .maghrib: 0])
        #expect(ParityWholeHour.shift(device: othersAnHourLater, api: Self.written) == 0)
        let othersAsWritten = Self.device(anchors: [60, 60, 60])
        #expect(ParityWholeHour.shift(device: othersAsWritten, api: Self.written) == 60)
    }

    @Test("Without all three anchors on both sides the API's clock is read as written",
          arguments: ParityWholeHour.anchors)
    func missingAnchor(_ prayer: ParityPrayer) {
        var api = Self.written
        api[prayer] = nil
        #expect(ParityWholeHour.shift(device: Self.device(every: 60), api: api) == 0)
        var device = Self.device(every: 60)
        device[prayer] = nil
        #expect(ParityWholeHour.shift(device: device, api: Self.written) == 0)
    }

    @Test("Anchors are measured the short way round midnight")
    func roundMidnight() {
        let api: [ParityPrayer: Int] = [.sunrise: 1_400, .zuhr: 1_420, .maghrib: 1_435]
        let device: [ParityPrayer: Int] = [.sunrise: 20, .zuhr: 40, .maghrib: 55]
        #expect(ParityWholeHour.shift(device: device, api: api) == 60)
        #expect(ParityWholeHour.shift(device: api, api: device) == -60)
    }
}

// MARK: Step 2, every prayer within ±2 min

extension ParityRuleTests {
    @Test("Every prayer within ±2 min, inclusive, keeps the rule", arguments: [-2, -1, 0, 1, 2])
    func within(_ gap: Int) {
        #expect(problems(Self.device(every: gap)).isEmpty)
    }

    @Test("Any prayer 3 min off fails, by name, and ʿAsr says it is not in the table", arguments: ParityPrayer.allCases)
    func outside(_ prayer: ParityPrayer) throws {
        for gap in [3, -3] {
            let found = problems(Self.device(except: [prayer: gap]))
            try #require(found.count == 1, "\(found)")
            #expect(found[0].hasPrefix("Testville 2027-02-20 ISNA school 1 (made up): \(prayer.rawValue) API "))
            #expect(found[0].contains("(\(signed(gap)) min)"), "\(found[0])")
            #expect(found[0].contains("not in the table of known API differences") == (prayer == .asr), "\(found[0])")
        }
    }

    @Test("On a whole-hour day every prayer is compared with the API's clock moved by exactly 60 min")
    func movedByTheHour() throws {
        #expect(problems(Self.device(every: 60, except: [.fajr: 62, .isha: 58])).isEmpty)
        #expect(problems(Self.device(every: -60, except: [.asr: -62, .maghrib: -58])).isEmpty)
        let late = problems(Self.device(every: 60, except: [.fajr: 63]))
        try #require(late.count == 1, "\(late)")
        #expect(late[0].contains("fajr API 06:00 moved +60 min to 07:00, device 07:03 (+3 min)"), "\(late[0])")
        let early = problems(Self.device(every: -60, except: [.isha: -63]))
        try #require(early.count == 1, "\(early)")
        #expect(early[0].contains("isha API 18:10 moved -60 min to 17:10, device 17:07 (-3 min)"), "\(early[0])")
    }

    @Test("The move is exactly 60 min, not the day's own gap: a day 55 min off leaves all six 5 min out")
    func exactlyAnHour() {
        #expect(problems(Self.device(every: 55)).count == 6)
        #expect(problems(Self.device(every: -65)).count == 6)
    }
}

// MARK: Step 3, the table of known API differences

extension ParityRuleTests {
    @Test("An ʿAsr in the table at exactly its pinned gap keeps the rule, as written or after the move")
    func pinned() {
        #expect(problems(Self.device(except: [.asr: 4]), known: [Self.entry]).isEmpty)
        #expect(problems(Self.device(every: 60, except: [.asr: 64]), known: [Self.entry]).isEmpty)
    }

    @Test("A pinned gap is exact: a minute either way, or the other sign, fails", arguments: [3, 5, -4, 64])
    func pinnedExactly(_ gap: Int) throws {
        let found = problems(Self.device(except: [.asr: gap]), known: [Self.entry])
        try #require(found.count == 1, "\(found)")
        #expect(found[0].contains("asr API 14:30"), "\(found[0])")
        #expect(found[0].contains("the table of known API differences pins +4 min"), "\(found[0])")
    }

    @Test("An entry now within ±2 min fails as stale", arguments: [-2, -1, 0, 1, 2])
    func stale(_ gap: Int) throws {
        let found = problems(Self.device(except: [.asr: gap]), known: [Self.entry])
        try #require(found.count == 1, "\(found)")
        #expect(found[0].contains("stale"), "\(found[0])")
    }

    @Test("An entry covers only its own city, date and school", arguments: [
        KnownAPIDifference(city: "Testville", date: "2027-02-20", school: 2, gapMinutes: 4),
        KnownAPIDifference(city: "Testville", date: "2027-02-21", school: 1, gapMinutes: 4),
        KnownAPIDifference(city: "Elsewhere", date: "2027-02-20", school: 1, gapMinutes: 4),
    ])
    func coversOnlyItself(_ other: KnownAPIDifference) throws {
        let found = problems(Self.device(except: [.asr: 4]), known: [other])
        try #require(found.count == 1, "\(found)")
        #expect(found[0].contains("not in the table of known API differences"), "\(found[0])")
    }

    @Test("The table is for ʿAsr alone: on a day in it, every other prayer is still held to ±2 min",
          arguments: ParityPrayer.allCases.filter { $0 != .asr })
    func noOtherException(_ prayer: ParityPrayer) throws {
        let found = problems(Self.device(except: [.asr: 4, prayer: 3]), known: [Self.entry])
        try #require(found.count == 1, "\(found)")
        #expect(found[0].contains(": \(prayer.rawValue) API "), "\(found[0])")
    }
}

// MARK: Step 3, the judge of the table's entries

extension ParityRuleTests {
    /// Iqaluit on 29 Nov 2026, school 1, with API clocks copied from the device's own and ʿAsr moved `asrGap` minutes.
    static func iqaluit(asrGap: Int) throws -> ParityObservation {
        let zone = try #require(TimeZone(identifier: "America/Iqaluit"))
        func observation(_ api: [ParityPrayer: Int]) -> ParityObservation {
            ParityObservation(
                label: "Iqaluit 2026-11-29 ISNA school 1 (made up)", city: "Iqaluit", latitude: 63.75,
                longitude: -68.52, date: DateComponents(year: 2026, month: 11, day: 29), method: .isna, school: 1,
                zone: zone, api: api
            )
        }
        let day = try #require(ParityVerdict.device(observation([:])))
        var api = ParityVerdict.clocks(day, school: 1, zone: zone)
        api[.asr] = api[.asr].map { $0 + asrGap }
        return observation(api)
    }

    static let iqaluitEntry = KnownAPIDifference(city: "Iqaluit", date: "2026-11-29", school: 1, gapMinutes: -3)

    @Test("The judge keeps an entry whose API ʿAsr is minutes from the sun's, the device's within 35 s")
    func judgeKeeps() throws {
        let found = ParityJudge.problems(Self.iqaluitEntry, recordings: [try Self.iqaluit(asrGap: 3)])
        #expect(found.isEmpty, "\(found)")
    }

    @Test("The judge refuses an entry whose API ʿAsr is no farther from the sun's than the device's")
    func judgeRefuses() throws {
        let found = ParityJudge.problems(Self.iqaluitEntry, recordings: [try Self.iqaluit(asrGap: 0)])
        #expect(found.contains { $0.contains("not more than 60 s from the sun's") }, "\(found)")
        #expect(found.contains { $0.contains("not farther from the sun's than the device's") }, "\(found)")
    }

    @Test("The judge refuses an entry for a city, date or school not in the recordings", arguments: [
        KnownAPIDifference(city: "Iqaluit", date: "2026-11-29", school: 2, gapMinutes: -3),
        KnownAPIDifference(city: "Iqaluit", date: "2026-11-30", school: 1, gapMinutes: -3),
        KnownAPIDifference(city: "Testville", date: "2026-11-29", school: 1, gapMinutes: -3),
    ])
    func judgeRefusesUnknown(_ entry: KnownAPIDifference) throws {
        let found = ParityJudge.problems(entry, recordings: [try Self.iqaluit(asrGap: 3)])
        #expect(found == ["\(entry.testDescription): not in the recordings"])
    }
}
