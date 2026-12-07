import Foundation

/// Whether the API's clocks for a day are a whole hour off the phone's (HUMAN-PENDING H-36, decided by Josh on
/// 7 Dec 2026: "Use the device when they're an hour apart").
///
/// The API's times are local clocks with no offset, read on the place's zone (`PrayerDay(standard:hanafi:calendar:)`).
/// The recordings (H-08) show days where islamicapi.com wrote them in an offset an hour from the phone's: on a clock
/// change it keeps the offset from the start of the day all day, and Vancouver and Edmonton in winter differ from
/// the phone's zone data. Read on the phone's clock, every time of such a day is an hour off.
///
/// Sunrise, Zuhr and Maghrib follow from the sun alone, so the API and the device agree on them whatever the method;
/// Fajr, ʿAsr and ʿIshaʾ can differ by method and high-latitude rule, so they say nothing about the clock.
enum WholeHourShift {
    /// An hour, give or take 5 minutes, as the rule was briefed. On the recorded days an hour off, each of the three
    /// was 59 to 61 minutes apart; on every other recorded day, within 2 minutes. The QA parity tolerance is 2
    /// minutes (13 QA §4.5), so a true one-hour shift reads 58 to 62; the band leaves 3 more minutes each side.
    static let minimumMinutes = 55
    static let maximumMinutes = 65

    /// True when the device's sunrise, Zuhr and Maghrib are each `minimumMinutes` to `maximumMinutes` (inclusive)
    /// from the API's, all later or all earlier.
    static func separates(api: PrayerDay, device: PrayerDay) -> Bool {
        let anchors: [KeyPath<PrayerDay, Date>] = [\.sunrise, \.zuhr, \.maghrib]
        let gaps = anchors.map { device[keyPath: $0].timeIntervalSince(api[keyPath: $0]) }
        let band = TimeInterval(minimumMinutes * 60)...TimeInterval(maximumMinutes * 60)
        return gaps.allSatisfy { band.contains($0) } || gaps.allSatisfy { band.contains(-$0) }
    }
}
