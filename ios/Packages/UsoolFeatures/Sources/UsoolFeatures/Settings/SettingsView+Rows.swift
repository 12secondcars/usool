import Foundation
import UsoolData
import UsoolDomain
import UsoolUI

/// The cards of docs/09 §7.9, in its order. A card's id is its route section's raw value, so Settings can scroll to it.
extension SettingsView {
    typealias Card = UsoolUI.SettingsSection

    var sections: [Card] {
        [prayerTimes, reminders, learning, zakah, privacy, notesLock, yourData, about].compactMap { $0 }
    }

    private var prayerTimes: Card {
        Card(id: SettingsSection.prayerTimes.rawValue, header: content.sections[.prayerTimes], rows: [
            SettingsRow(id: "settings.location", title: content.row("location"), kind: .navigation(
                value: settings.placeName ?? (settings.isUsingDevice ? content.useMyLocation : nil),
                action: chooseLocation
            )),
            SettingsRow(id: "settings.method", title: content.row("method"), kind: .picker(
                value: content.methods[settings.method] ?? "", action: { choose(.method) }
            )),
            SettingsRow(id: "settings.asr", title: content.row("asr"), kind: .picker(
                value: content.asrTimes[settings.asrTime] ?? "", action: { choose(.asr) }
            )),
        ])
    }

    private var reminders: Card {
        let prayers = LoggedPrayer.allCases.map { prayer in
            SettingsRow(id: "settings.reminder.\(prayer.rawValue)", title: content.prayers[prayer] ?? "", kind: .toggle(
                isOn: settings.reminder(prayer), onChange: { setReminder($0, for: prayer) }
            ))
        }
        let quiet = SettingsRow(id: "settings.quietHours", title: content.row("quietHours"), kind: .toggle(
            isOn: settings.quietHours, onChange: { settings.setQuietHours($0) }
        ))
        return Card(id: "reminders", header: content.row("reminders"), rows: prayers + [quiet])
    }

    private var learning: Card {
        Card(id: SettingsSection.learning.rawValue, header: content.sections[.learning], rows: [
            SettingsRow(id: "settings.school", title: content.row("school"), kind: .picker(
                value: content.schools[settings.school] ?? "", action: { choose(.school) }
            )),
            SettingsRow(id: "settings.start", title: content.row("start"), kind: .picker(
                value: settings.startPoint.flatMap { content.startPoints[$0] } ?? "", action: { choose(.start) }
            )),
            SettingsRow(id: "settings.arabic", title: content.row("arabic"), kind: .toggle(
                isOn: settings.showArabic, onChange: { settings.setShowArabic($0) }
            )),
            SettingsRow(id: "settings.tour", title: content.row("tour"), kind: .navigation(
                value: nil, action: actions.replayTour
            )),
        ])
    }

    private var zakah: Card {
        let code = settings.currency ?? device.regionCurrency ?? ZakatModel.fallbackCurrency
        return Card(id: SettingsSection.zakah.rawValue, header: content.sections[.zakah], rows: [
            SettingsRow(id: "settings.currency", title: content.row("currency"), kind: .picker(
                value: Currencies.name(code), action: { choose(.currency) }
            )),
        ])
    }

    private var privacy: Card {
        Card(
            id: SettingsSection.privacy.rawValue, header: content.sections[.privacy], footer: content.analyticsNote,
            rows: [
                SettingsRow(id: "settings.analytics", title: content.analytics, kind: .toggle(
                    isOn: settings.analyticsOptIn, onChange: { settings.setAnalytics($0) }
                )),
            ]
        )
    }

    /// Offered only when the phone has a passcode, or while the lock is on (so it can be turned off).
    private var notesLock: Card? {
        let canLock = switch device.biometrics.availability() {
        case .faceID, .touchID, .opticID, .passcodeOnly: true
        case .noPasscode, .unavailable: false
        }
        guard canLock || settings.notesLock else { return nil }
        return Card(id: "privacy.lock", footer: content.faceIDFooter, rows: [
            SettingsRow(id: "settings.notesLock", title: content.faceIDLabel, kind: .toggle(
                isOn: settings.notesLock, onChange: { setNotesLock($0) }
            )),
        ])
    }

    private var yourData: Card {
        Card(id: "privacy.data", rows: [
            SettingsRow(id: "settings.export", title: content.row("export"), kind: .navigation(
                value: nil, action: exportData
            )),
            SettingsRow(id: "settings.reset", title: content.row("reset"), kind: .destructive(action: askToReset)),
        ])
    }

    private var about: Card {
        Card(id: SettingsSection.about.rawValue, header: content.sections[.about], rows: [
            SettingsRow(id: "settings.why", title: content.row("why"), kind: .navigation(
                value: nil, action: { show(.why) }
            )),
            SettingsRow(id: "settings.content", title: content.row("content"), kind: .navigation(
                value: nil, action: { show(.content) }
            )),
            SettingsRow(id: "settings.version", title: content.version(device.version), kind: .value("")),
        ])
    }
}

/// The currencies Settings offers for the nisab: the region's first, then a short list (H-56). One the API does not
/// support falls back to CAD in the lesson, as the region's does.
enum Currencies {
    static let common = [
        "CAD", "USD", "GBP", "EUR", "AUD", "NZD", "ZAR", "INR", "PKR", "BDT", "MYR", "SGD", "AED", "SAR",
    ]

    static func offered(region: String?) -> [String] {
        guard let region, !common.contains(region) else { return common }
        return [region] + common
    }

    /// The system's name for the currency ("Canadian Dollar"), or its code.
    static func name(_ code: String, locale: Locale = .current) -> String {
        locale.localizedString(forCurrencyCode: code) ?? code
    }
}
