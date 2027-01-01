import Foundation
import UsoolDomain
import UsoolUI

/// Every word Today shows around the pack's lesson and stage text, from the catalog's `today.*` keys (docs/09 §7.4,
/// split at the Home frame's middle dots under H-43 (c)).
struct TodayContent {
    struct DimensionWords: Equatable {
        let name: String
        let sub: String
    }

    let title: String
    let greeting: String
    let replayTour: String
    let circle: String
    /// The gear's label: the screen's own name (09 §7.9).
    let settings: String
    let nextPrayerKicker: String
    let noLocation: NextPrayerCard.NoLocation
    let dimensionsTitle: String
    let dhikrKicker: String
    let dhikrSalawat: String
    let essential: String
    /// After Large steps (G3-10): "Later" on the offer to mark, and the line once it is marked.
    let later: String
    let firstPrayerLine: String
    private let copy: AppCopy
    private let locale: Locale

    init(copy: AppCopy, locale: Locale = .current) {
        self.copy = copy
        self.locale = locale
        title = copy("today.title")
        greeting = copy("today.greeting")
        replayTour = copy("today.replayTour")
        circle = copy("today.circle")
        settings = copy("settings.title")
        nextPrayerKicker = copy("today.nextPrayerKicker")
        noLocation = NextPrayerCard.NoLocation(
            title: copy("empty.noLocation.title"), message: copy("empty.noLocation.body"),
            primaryTitle: copy("today.noLocation.useLocation"), secondaryTitle: copy("today.noLocation.chooseCity")
        )
        dimensionsTitle = copy("today.dimensionsTitle")
        dhikrKicker = copy("today.dhikrKicker")
        dhikrSalawat = copy("today.dhikrSalawat")
        later = copy("largeSteps.later")
        firstPrayerLine = copy("today.firstPrayerLine")
        essential = copy("path.essential")
    }

    func dimension(_ dimension: PathProgress.Dimension) -> DimensionWords {
        DimensionWords(
            name: copy("today.\(dimension.rawValue).name"), sub: copy("today.\(dimension.rawValue).sub")
        )
    }

    /// The Continue kicker, then the stage after a middle dot (Home.dc.html line 67).
    func kicker(for lesson: TodayModel.Continue) -> String {
        let stage = copy("today.continueStage", ["n": String(lesson.stageNumber), "stageTitle": lesson.stageTitle])
        return "\(copy("today.continue")) · \(stage)"
    }

    /// The lesson's place, its steps when it has any, and its minutes, joined by middle dots (line 71).
    func meta(for lesson: TodayModel.Continue) -> String {
        var parts = [copy("today.lessonPosition", ["n": String(lesson.position), "count": String(lesson.count)])]
        if let steps = lesson.steps {
            parts.append(copy("today.steps", ["count": String(steps)]))
        }
        parts.append(copy("today.minutes", ["minutes": String(lesson.minutes)]))
        return parts.joined(separator: " · ")
    }

    /// The counter's label: the part of `today.dhikrA11y` before the count ("Count one blessing"). The counter adds
    /// "3 of 10" itself, so the whole sentence would read the count twice (docs/11, DhikrCounter).
    var dhikrLabel: String {
        let sentence = copy("today.dhikrA11y")
        let label = sentence.components(separatedBy: "{count}").first ?? sentence
        return label.trimmingCharacters(in: CharacterSet(charactersIn: ". ").union(.whitespaces))
    }

    // MARK: Prayer times

    /// "Assalamu alaykum · 19 Jumada al-Thani" (line 26): the Hijri date only when the API named its month. The month
    /// name is the API's, passed through; the device has none to give (no hand-typed names).
    func greeting(hijri: HijriDate?) -> String {
        guard let hijri, let month = hijri.monthName, !month.isEmpty else { return greeting }
        return "\(greeting) · \(copy("today.hijri", ["day": String(hijri.day), "month": month]))"
    }

    func name(of prayer: PrayerName) -> String { copy("today.prayer.\(prayer.rawValue)") }

    /// "Mark ʿAsr as prayed" (PRD 6.8).
    func markPrayed(_ prayer: PrayerName) -> String { copy("largeSteps.markPrayed", ["prayer": name(of: prayer)]) }

    /// "2:24 PM", on the place's clock.
    func time(_ date: Date, in timeZone: TimeZone) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, timeZone: timeZone))
    }

    /// "2:24", under a tick (the frame prints no AM or PM there).
    func shortTime(_ date: Date, in timeZone: TimeZone) -> String {
        // The locale's own hour and minute pattern ("h:mm a" in English), less its day period.
        let pattern = DateFormatter.dateFormat(fromTemplate: "jmm", options: 0, locale: locale) ?? "H:mm"
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern.replacingOccurrences(of: "a", with: "").trimmingCharacters(in: .whitespaces)
        return formatter.string(from: date)
    }

    /// The line under the name (`today.prayerDesc.*`), with its times filled.
    func description(_ description: PrayerDescription, in timeZone: TimeZone) -> String {
        switch description {
        case let .fajr(sunrise): copy(description.catalogKey, ["sunrise": time(sunrise, in: timeZone)])
        case let .asr(hanafiAsr): copy(description.catalogKey, ["hanafiAsr": time(hanafiAsr, in: timeZone)])
        case let .asrHanafi(standardAsr): copy(description.catalogKey, ["standardAsr": time(standardAsr, in: timeZone)])
        case .zuhr, .maghrib, .isha: copy(description.catalogKey)
        }
    }

    /// What VoiceOver says for a tick, and the not-started toast's words.
    func spoken(_ prayer: PrayerName, time date: Date, state: PrayerTickState, in timeZone: TimeZone) -> String {
        let values = ["prayer": name(of: prayer), "time": time(date, in: timeZone)]
        switch state {
        case .done: return copy("today.markedA11y", values)
        case .todo: return copy("today.unmarkedA11y", values)
        case .notStarted: return copy("today.notStartedToast", values)
        }
    }

    /// `today.undo` holds the message and, in bold, the button: "Marked {prayer} as prayed. **Undo**".
    func undo(_ prayer: PrayerName) -> (message: String, action: String) {
        let text = copy("today.undo", ["prayer": name(of: prayer)])
        let parts = text.components(separatedBy: "**")
        let message = parts[0].trimmingCharacters(in: .whitespaces)
        return (message, parts.count > 1 ? parts[1] : "")
    }

    var walkthrough: String { copy("today.openWalkthrough") }
}
