import UsoolDomain

/// A screen pushed onto a tab's navigation stack (PRD §4.2). Tabs, the Opening, Welcome and the tour are not routes:
/// they are `UsoolTab` and `AppRootModel.Phase`.
public enum AppRoute: Hashable, Sendable {
    /// Any lesson. Lessons 3.3, 3.5, 3.6 and 3.9 render through their own templates; "3.7" opens the Prayer tab
    /// instead (`AppNavigator.open`).
    case lesson(id: String)
    case checkIn(lessonId: String)
    case qiblah
    case names
    case word(setId: String, wordId: String)
    /// Part 1 or 2 of Schools compared.
    case schoolsCompare(part: Int)
    case circle
    case settings(section: SettingsSection?)
}

/// A screen shown over everything, with no tab bar.
public enum AppCover: String, Hashable, Identifiable, Sendable {
    /// How to pray, one step per screen (PRD §6.8).
    case largeSteps

    public var id: String { rawValue }
}

/// The sections of Settings, in PRD §6.17 order.
public enum SettingsSection: String, CaseIterable, Hashable, Sendable {
    case prayerTimes, learning, zakah, privacy, about
}

/// The lesson that is the Prayer tab (PRD §4.2, §6.10).
enum PrayerTabLesson {
    static let id = "3.7"
}
