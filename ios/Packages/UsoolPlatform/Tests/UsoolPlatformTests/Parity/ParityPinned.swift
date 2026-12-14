import Foundation

// The two lists the restated parity rule pins by name (H-36, Josh, 8 Dec 2026). Each is checked both ways by
// `PrayerParityTests`: a recording that leaves or joins either list fails a test, by name.

/// What the platform's zone data says about Vancouver and Edmonton in winter. The whole-hour days depend on it, so
/// the pinned set does too. macOS with zone data 2026c or later keeps both on daylight time all year (UTC-7 and
/// UTC-6); the iOS 26.5 simulator resolves zones from the data bundled with ICU, which still moves them to standard
/// time in winter (UTC-8 and UTC-7). The API writes PST and MST in winter, so on the first the device is an hour
/// later all winter, and on the second the two agree in winter and differ on the autumn clock-change day instead.
enum WesternCanadaWinter: Sendable, CaseIterable {
    case daylightAllYear
    case standardTime

    /// Zones that keep this state's clock for Vancouver and Edmonton on every recorded date (29 Nov 2026 to 21 Dec
    /// 2027) whatever the zone data says about the two cities: Phoenix and Regina stay on UTC-7 and UTC-6 all year;
    /// Los Angeles and Denver change clocks as Vancouver and Edmonton did before, with standard time in winter. A
    /// run has only one zone data, so these are how the other state's pinned days are still checked by name.
    var standInZones: [String: String] {
        switch self {
        case .daylightAllYear: ["Vancouver": "America/Phoenix", "Edmonton": "America/Regina"]
        case .standardTime: ["Vancouver": "America/Los_Angeles", "Edmonton": "America/Denver"]
        }
    }

    /// Nil when the zone data is neither: one city changed without the other, or some third rule.
    static let current: WesternCanadaWinter? = {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        guard let winterNoon = utc.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 12)),
              let vancouver = TimeZone(identifier: "America/Vancouver"),
              let edmonton = TimeZone(identifier: "America/Edmonton") else { return nil }
        switch (vancouver.secondsFromGMT(for: winterNoon) / 3_600, edmonton.secondsFromGMT(for: winterNoon) / 3_600) {
        case (-7, -6): return .daylightAllYear
        case (-8, -7): return .standardTime
        default: return nil
        }
    }()
}

extension ParityObservation {
    /// The same recording, read on another zone's wall clock.
    func on(_ zone: TimeZone) -> ParityObservation {
        ParityObservation(
            label: label, city: city, latitude: latitude, longitude: longitude, date: date, method: method,
            school: school, zone: zone, api: api
        )
    }
}

extension ParityWholeHour {
    /// The recorded city-days the API wrote a whole hour off the device's wall clock (H-36 (a)) under the zone data
    /// this run has: the clock-change days every platform shares, plus the Vancouver and Edmonton days that follow
    /// from `winter`. 28 city-days where they keep daylight time all year, 24 where they do not.
    static func pinnedDays(_ winter: WesternCanadaWinter) -> [WholeHourDay] {
        switch winter {
        case .daylightAllYear: clockChangeDays + westernCanadaOnDaylightAllYear
        case .standardTime: clockChangeDays + westernCanadaOnStandardTime
        }
    }

    /// The 2027 clock-change days, where the API keeps the offset from the start of the day all day. The same under
    /// either zone data: on 14 Mar the device in Vancouver and Edmonton is on daylight time both ways.
    static let clockChangeDays: [WholeHourDay] = [
        // North America, 14 Mar 2027: the API stays on standard time all day.
        .init(city: "Toronto", date: "2027-03-14", shift: 60),
        .init(city: "Montreal", date: "2027-03-14", shift: 60),
        .init(city: "Vancouver", date: "2027-03-14", shift: 60),
        .init(city: "Edmonton", date: "2027-03-14", shift: 60),
        .init(city: "Halifax", date: "2027-03-14", shift: 60),
        .init(city: "Iqaluit", date: "2027-03-14", shift: 60),
        .init(city: "New York", date: "2027-03-14", shift: 60),
        .init(city: "Chicago", date: "2027-03-14", shift: 60),
        .init(city: "Houston", date: "2027-03-14", shift: 60),
        // North America, 7 Nov 2027: the API stays on daylight time all day.
        .init(city: "Toronto", date: "2027-11-07", shift: -60),
        .init(city: "Montreal", date: "2027-11-07", shift: -60),
        .init(city: "Halifax", date: "2027-11-07", shift: -60),
        .init(city: "Iqaluit", date: "2027-11-07", shift: -60),
        .init(city: "New York", date: "2027-11-07", shift: -60),
        .init(city: "Chicago", date: "2027-11-07", shift: -60),
        .init(city: "Houston", date: "2027-11-07", shift: -60),
        // Europe, 28 Mar 2027 and 31 Oct 2027.
        .init(city: "London", date: "2027-03-28", shift: 60),
        .init(city: "Birmingham", date: "2027-03-28", shift: 60),
        .init(city: "Paris", date: "2027-03-28", shift: 60),
        .init(city: "London", date: "2027-10-31", shift: -60),
        .init(city: "Birmingham", date: "2027-10-31", shift: -60),
        .init(city: "Paris", date: "2027-10-31", shift: -60),
    ]

    /// Daylight time all year: the API's PST and MST are an hour behind the device every winter day, and on 7 Nov
    /// 2027 the API's daylight time is the device's own offset, so that day is not a whole-hour day.
    static let westernCanadaOnDaylightAllYear: [WholeHourDay] = [
        .init(city: "Vancouver", date: "2026-11-29", shift: 60),
        .init(city: "Edmonton", date: "2026-11-29", shift: 60),
        .init(city: "Vancouver", date: "2027-02-20", shift: 60),
        .init(city: "Edmonton", date: "2027-02-20", shift: 60),
        .init(city: "Vancouver", date: "2027-12-21", shift: 60),
        .init(city: "Edmonton", date: "2027-12-21", shift: 60),
    ]

    /// Standard time in winter: the device and the API agree all winter, and on 7 Nov 2027 the API stays on daylight
    /// time all day like every other North American city.
    static let westernCanadaOnStandardTime: [WholeHourDay] = [
        .init(city: "Vancouver", date: "2027-11-07", shift: -60),
        .init(city: "Edmonton", date: "2027-11-07", shift: -60),
    ]
}

extension KnownAPIDifference {
    /// ʿAsr cases where the API is over a minute from the sun's time and the device within 35 s (H-36, `ParityJudge`);
    /// entries are added only with Josh's approval. Gaps are device minus API, after the whole-hour move.
    static let table: [KnownAPIDifference] = [
        .init(city: "Iqaluit", date: "2026-11-29", school: 1, gapMinutes: -6),
        .init(city: "Iqaluit", date: "2026-11-29", school: 2, gapMinutes: -4),
        .init(city: "Iqaluit", date: "2027-02-20", school: 1, gapMinutes: 4),
        .init(city: "Iqaluit", date: "2027-03-14", school: 1, gapMinutes: 3),
        .init(city: "Iqaluit", date: "2027-11-07", school: 1, gapMinutes: -5),
        .init(city: "Iqaluit", date: "2027-11-07", school: 2, gapMinutes: -3),
        .init(city: "Paris", date: "2027-10-31", school: 1, gapMinutes: -3),
    ]
}
