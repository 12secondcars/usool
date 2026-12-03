import Foundation

/// How Fajr and ʿIshaʾ are bounded where twilight lasts much of the night (CLAUDE.md "High latitudes").
/// Until Josh answers H-04 the device uses Adhan Swift's recommended rule, read by distance from the equator: a
/// seventh of the night beyond 48° north or south, the middle of the night nearer the equator.
public enum HighLatitudeRule: String, CaseIterable, Sendable {
    /// Fajr no earlier, and ʿIshaʾ no later, than the middle of the night.
    case middleOfTheNight
    /// Fajr no earlier than the last seventh of the night; ʿIshaʾ no later than the end of the first seventh.
    case seventhOfTheNight
    /// A fraction of the night from the method's angle divided by 60.
    case twilightAngle
}

/// Says that a day's Fajr or ʿIshaʾ was set by the high-latitude rule rather than the sun's angle, so the UI
/// can show a note with that day (PR-8). The wording is the UI's (String Catalog), not this type's.
public struct HighLatitudeNote: Hashable, Sendable {
    public let rule: HighLatitudeRule
    /// Fajr, ʿIshaʾ or both.
    public let prayers: Set<PrayerName>

    public init(rule: HighLatitudeRule, prayers: Set<PrayerName>) {
        self.rule = rule
        self.prayers = prayers
    }
}

extension PrayerCalculationMethod {
    /// The conservative default until Josh decides (HUMAN-PENDING H-04, decision log 1 Dec 2026): ISNA in
    /// North America, taken as Canada and the United States, and when the region is unknown (the
    /// `Profile.calcMethod` default); Muslim World League everywhere else.
    public static func conservativeDefault(forRegion regionCode: String?) -> PrayerCalculationMethod {
        guard let regionCode else { return .isna }
        return ["CA", "US"].contains(regionCode.uppercased()) ? .isna : .muslimWorldLeague
    }
}
