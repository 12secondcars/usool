// The two lists the restated parity rule pins by name (H-36, Josh, 8 Dec 2026). Each is checked both ways by
// `PrayerParityTests`: a recording that leaves or joins either list fails a test, by name.

extension ParityWholeHour {
    /// The recorded city-days the API wrote a whole hour off the device's wall clock (H-36 (a)): the 2027 clock-change
    /// days, where the API keeps the offset from the start of the day all day, and Vancouver and Edmonton in winter,
    /// where the API is on PST and MST and the device's zone data (2026c) keeps UTC-7 and UTC-6 all year.
    static let pinnedDays: [WholeHourDay] = [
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
        // North America, 7 Nov 2027: the API stays on daylight time all day. Not Vancouver and Edmonton, where the
        // API's daylight time is the device's offset all year.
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
        // Vancouver and Edmonton in winter.
        .init(city: "Vancouver", date: "2026-11-29", shift: 60),
        .init(city: "Edmonton", date: "2026-11-29", shift: 60),
        .init(city: "Vancouver", date: "2027-02-20", shift: 60),
        .init(city: "Edmonton", date: "2027-02-20", shift: 60),
        .init(city: "Vancouver", date: "2027-12-21", shift: 60),
        .init(city: "Edmonton", date: "2027-12-21", shift: 60),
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
