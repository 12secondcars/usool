import Foundation

/// The Hijri date shown with a civil date (Today's greeting, the Prayer tab).
///
/// It is the API's date for the civil date when the API sent one (CLAUDE.md "Hijri date"); otherwise the phone's
/// Umm al-Qura calendar (PRD §3), which VoiceOver reads as approximate (Content Spec §8). It does not change at
/// Maghrib: it follows the civil date.
public struct HijriDate: Hashable, Sendable {
    public let day: Int
    /// 1 to 12. Offline, the UI names the month from this number through the String Catalog.
    public let month: Int
    public let year: Int
    /// The API's month name exactly as sent; nil when calculated on the phone.
    public let monthName: String?
    public let source: PrayerTimeSource

    public init(day: Int, month: Int, year: Int, monthName: String?, source: PrayerTimeSource) {
        self.day = day
        self.month = month
        self.year = year
        self.monthName = monthName
        self.source = source
    }

    /// The API's date when it is a real Hijri date (day 1 to 30, month 1 to 12), else the phone's.
    public static func shown(api: APIHijriDate?, for date: CivilDate) -> HijriDate {
        guard let api, (1...30).contains(api.day), (1...12).contains(api.month) else { return offline(for: date) }
        return HijriDate(day: api.day, month: api.month, year: api.year, monthName: api.monthName, source: .api)
    }

    /// The Umm al-Qura calendar's date for a civil date, read at noon UTC so it depends on the date alone.
    public static func offline(for date: CivilDate) -> HijriDate {
        let noon = Date(timeIntervalSince1970: TimeInterval(date.daysSinceEpoch * 86_400 + 43_200))
        return HijriDate(
            day: ummAlQura.component(.day, from: noon),
            month: ummAlQura.component(.month, from: noon),
            year: ummAlQura.component(.year, from: noon),
            monthName: nil,
            source: .device
        )
    }

    private static let ummAlQura: Calendar = {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = .gmt
        return calendar
    }()
}
