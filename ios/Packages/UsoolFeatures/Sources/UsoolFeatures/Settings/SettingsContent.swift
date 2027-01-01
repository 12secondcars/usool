import Foundation
import UsoolData
import UsoolDomain

/// Settings' words (PRD §6.17, docs/09 §7.9): the catalog's `settings.*` keys, with the prayer names Today uses, the
/// school and starting-point names Welcome uses, and the location and Face ID words of §7.6.
struct SettingsContent {
    let title: String
    let back: String
    let sections: [SettingsSection: String]
    let rows: [String: String]
    let asrTimes: [AsrTime: String]
    let methods: [PrayerCalculationMethod: String]
    let prayers: [LoggedPrayer: String]
    let schools: [SchoolOfLaw: String]
    let startPoints: [PathProgress.StartPoint: String]
    let analytics: String
    let analyticsNote: String
    let faceIDLabel: String
    let faceIDFooter: String
    let faceIDReason: String
    let resetTitle: String
    let resetMessage: String
    let resetButton: String
    let resetCancel: String
    let why: String
    let contentChecked: String
    let useMyLocation: String
    let chooseCity: String
    let permissionTitle: String
    let permissionBody: String
    let remindersTitle: String
    let remindersBody: String
    let remindersAllow: String
    let remindersLater: String
    let search: String
    let noResults: String
    let searchError: String
    let retry: String
    private let versionFormat: String

    init(copy: AppCopy) {
        title = copy("settings.title")
        back = copy("settings.back")
        sections = Dictionary(uniqueKeysWithValues: SettingsSection.allCases.map {
            ($0, copy("settings.section.\($0.rawValue)"))
        })
        rows = Dictionary(uniqueKeysWithValues: Self.rowKeys.map { ($0, copy("settings.row.\($0)")) })
        asrTimes = [
            .followsSchool: copy("settings.asr.school"), .standard: copy("settings.asr.standard"),
            .hanafi: copy("settings.asr.hanafi"),
        ]
        methods = [
            .isna: copy("settings.method.isna"), .muslimWorldLeague: copy("settings.method.muslimWorldLeague"),
            .ummAlQura: copy("settings.method.ummAlQura"), .egyptian: copy("settings.method.egyptian"),
            .karachi: copy("settings.method.karachi"),
        ]
        prayers = Dictionary(uniqueKeysWithValues: LoggedPrayer.allCases.map {
            ($0, copy("today.prayer.\($0.rawValue)"))
        })
        schools = Dictionary(uniqueKeysWithValues: SchoolOfLaw.allCases.map {
            ($0, copy("welcome.school.\($0.rawValue)"))
        })
        startPoints = Dictionary(uniqueKeysWithValues: PathProgress.StartPoint.allCases.map {
            ($0, copy("welcome.startQuestion.\($0.rawValue).label"))
        })
        analyticsNote = copy("settings.privacy.analyticsNote")
        faceIDLabel = copy("permissions.faceID.settingLabel")
        faceIDFooter = copy("permissions.faceID.settingFooter")
        faceIDReason = copy("permissions.faceID.reason")
        resetTitle = copy("settings.privacy.reset.title")
        resetMessage = copy("settings.privacy.reset.message")
        resetButton = copy("settings.privacy.reset.button")
        resetCancel = copy("settings.privacy.reset.cancel")
        why = copy("settings.about.why")
        contentChecked = copy("settings.about.content")
        useMyLocation = copy("permissions.location.allow")
        chooseCity = copy("permissions.location.city")
        permissionTitle = copy("permissions.location.title")
        permissionBody = copy("permissions.location.body")
        remindersTitle = copy("permissions.notifications.title")
        remindersBody = copy("permissions.notifications.body")
        remindersAllow = copy("permissions.notifications.allow")
        remindersLater = copy("permissions.notifications.later")
        search = copy("settings.location.search")
        noResults = copy("settings.location.noResults")
        searchError = copy("settings.location.error")
        retry = copy("settings.location.retry")
        versionFormat = copy("settings.row.version")
        analytics = copy("settings.privacy.analytics")
    }

    /// The rows, in the order of docs/09 §7.9.
    static let rowKeys = [
        "location", "method", "asr", "reminders", "quietHours", "school", "start", "arabic", "tour", "currency",
        "export", "reset", "why", "content", "share", "licences",
    ]

    func row(_ key: String) -> String { rows[key] ?? "" }

    func version(_ number: String) -> String {
        versionFormat.replacingOccurrences(of: "{v}", with: number)
    }
}
