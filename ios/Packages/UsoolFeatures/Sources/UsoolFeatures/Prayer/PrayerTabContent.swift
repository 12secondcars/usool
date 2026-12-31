import Foundation
import UsoolDomain
import UsoolUI

/// Every word the Prayer tab shows around lesson 3.7's own text, from the catalog's `prayerTab.*` keys (docs/09
/// §7.16, verbatim from prototype/Times.dc.html), with the times filled in on the place's clock.
struct PrayerTabContent {
    let title: String
    let howToPray: String
    let markLearned: String
    let deviceNote: String
    let noLocation: NextPrayerCard.NoLocation
    let fastingTitle: String
    let fastingNote: String
    let avoidTitle: String
    private let today: TodayContent
    private let copy: AppCopy
    private let locale: Locale

    init(copy: AppCopy, locale: Locale = .current) {
        self.copy = copy
        self.locale = locale
        today = TodayContent(copy: copy, locale: locale)
        title = copy("prayerTab.title")
        howToPray = copy("prayerTab.howToPray")
        markLearned = copy("prayerTab.markLearned")
        deviceNote = copy("error.timesOffline.body")
        noLocation = today.noLocation
        fastingTitle = copy("prayerTab.fasting.title")
        fastingNote = copy("prayerTab.fasting.note")
        avoidTitle = copy("prayerTab.avoid.title")
    }

    // MARK: Header

    /// "Toronto · Sun 29 Nov 2026" (line 26): the place, when it has a name, then the date on the place's clock.
    func placeDate(place: String?, date: Date, in timeZone: TimeZone) -> String {
        var style = Date.VerbatimFormatStyle(
            format: "\(weekday: .abbreviated) \(day: .defaultDigits) \(month: .abbreviated) \(year: .defaultDigits)",
            locale: locale, timeZone: timeZone, calendar: Calendar(identifier: .gregorian)
        )
        style.locale = locale
        let shown = date.formatted(style)
        guard let place, !place.isEmpty else { return shown }
        return "\(place) · \(shown)"
    }

    /// "19 Jumada al-Thani 1448 AH" (line 28), only when the API named the month (the device has no names to give).
    func hijri(_ hijri: HijriDate) -> String? {
        guard let month = hijri.monthName, !month.isEmpty else { return nil }
        return copy("prayerTab.hijri", ["day": String(hijri.day), "month": month, "year": String(hijri.year)])
    }

    // MARK: Prayers

    func name(of prayer: PrayerName) -> String { today.name(of: prayer) }

    func englishName(_ prayer: PrayerName) -> String { copy("prayerTab.en.\(prayer.rawValue)") }

    func time(_ date: Date, in timeZone: TimeZone) -> String { today.time(date, in: timeZone) }

    func shortTime(_ date: Date, in timeZone: TimeZone) -> String { today.shortTime(date, in: timeZone) }

    /// The line under a card (`prayerTab.window.*`), with sunrise or the other ʿAsr filled in.
    func window(_ prayer: PrayerName, on day: PrayerTabDay, in timeZone: TimeZone) -> String {
        guard let description = day.prayers.first(where: { $0.name == prayer })?.description else { return "" }
        return switch description {
        case let .fajr(sunrise): copy("prayerTab.window.fajr", ["sunrise": time(sunrise, in: timeZone)])
        case let .asr(hanafiAsr): copy("prayerTab.window.asr", ["hanafiAsr": time(hanafiAsr, in: timeZone)])
        case let .asrHanafi(standardAsr):
            copy("prayerTab.window.asrHanafi", ["standardAsr": time(standardAsr, in: timeZone)])
        case .zuhr: copy("prayerTab.window.zuhr")
        case .maghrib: copy("prayerTab.window.maghrib")
        case .isha: copy("prayerTab.window.isha")
        }
    }

    // MARK: Fast and times to avoid

    func fastingLine(_ key: String, _ date: Date, in timeZone: TimeZone) -> FastingCard.Line {
        let shown = time(date, in: timeZone)
        return FastingCard.Line(label: copy("prayerTab.fasting.\(key)"), value: shown, spokenValue: shown)
    }

    /// "10h 39m", and "10 hours, 39 minutes" for VoiceOver, in the reader's language.
    func length(_ seconds: TimeInterval) -> FastingCard.Line {
        let minutes = Duration.seconds((seconds / 60).rounded() * 60)
        func format(_ width: Duration.UnitsFormatStyle.UnitWidth) -> String {
            minutes.formatted(.units(allowed: [.hours, .minutes], width: width).locale(locale))
        }
        return FastingCard.Line(
            label: copy("prayerTab.fasting.length"), value: format(.narrow), spokenValue: format(.wide)
        )
    }

    /// Sunrise, before noon and sunset, "7:29–7:44" as the frame prints them; VoiceOver hears the full interval.
    func avoid(_ windows: AvoidWindows, in timeZone: TimeZone) -> [AvoidTimesList.Item] {
        let spans = [("sunrise", windows.sunrise), ("beforeNoon", windows.beforeNoon), ("sunset", windows.sunset)]
        return spans.map { key, span in
            let spoken = Date.IntervalFormatStyle(date: .omitted, time: .shortened, locale: locale, timeZone: timeZone)
                .format(span.start..<span.end)
            return AvoidTimesList.Item(
                label: copy("prayerTab.avoid.\(key)"),
                span: "\(shortTime(span.start, in: timeZone))–\(shortTime(span.end, in: timeZone))",
                spokenSpan: spoken
            )
        }
    }

    // MARK: Footnote

    func methodName(_ method: PrayerCalculationMethod) -> String {
        let key = switch method {
        case .isna: "isna"
        case .karachi: "karachi"
        case .muslimWorldLeague: "muslimWorldLeague"
        case .ummAlQura: "ummAlQura"
        case .egyptian: "egyptian"
        }
        return copy("prayerTab.method.\(key)")
    }

    /// "Times: ISNA method. ʿAsr at one shadow-length (Maliki, Shafiʿi, Hanbali); Hanafi ʿAsr 3:01 PM." (line 99), or
    /// its Hanafi form for a Hanafi reader.
    func footnote(method: PrayerCalculationMethod, on day: PrayerTabDay, in timeZone: TimeZone) -> String {
        let name = methodName(method)
        if day.followsHanafiAsr {
            return copy("prayerTab.footnoteHanafi", ["method": name, "standardAsr": time(day.day.asr, in: timeZone)])
        }
        return copy("prayerTab.footnote", ["method": name, "hanafiAsr": time(day.day.asrHanafi, in: timeZone)])
    }
}
