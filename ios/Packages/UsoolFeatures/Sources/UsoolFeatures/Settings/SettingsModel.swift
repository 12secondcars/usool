import Foundation
import Observation
import UsoolData
import UsoolDomain
import UsoolPlatform

/// Settings (G3-18, PRD §6.17). Every change applies at once: the place, method, school and starting point are
/// saved to the profile; reminders, Show Arabic and the currency to `SettingsRepository`. A change that moves prayer
/// times or reminders (place, method, school, a reminder) calls `remindersChanged`, so the schedule is rebuilt
/// (PRD §7.2).
@MainActor
@Observable
final class SettingsModel {
    private(set) var profile: ProfileRecord?
    private(set) var showArabic: Bool
    private(set) var currency: String?
    private(set) var asrTime: AsrTime
    private(set) var quietHours: Bool
    private(set) var analyticsOptIn: Bool
    private(set) var notesLock: Bool
    private(set) var asksForLocation = false
    /// The user said no to location (now or before): "Use my location" cannot work until they allow it in Settings.
    private(set) var locationDenied = false
    /// The prayer whose reminder the user just turned on while the system has not asked yet: the reminders prompt
    /// shows first (docs/10 §2.2).
    private(set) var asksForNotifications: LoggedPrayer?
    private var reminders: [LoggedPrayer: Bool]

    private let settings: SettingsRepository
    private let location: any LocationProviding
    private let notifications: any NotificationAuthorizing
    private let save: (ProfileRecord) async -> Void
    private let remindersChanged: () -> Void

    init(
        profile: ProfileRecord?, settings: SettingsRepository, location: any LocationProviding,
        notifications: any NotificationAuthorizing,
        save: @escaping (ProfileRecord) async -> Void, remindersChanged: @escaping () -> Void
    ) {
        self.profile = profile
        self.settings = settings
        self.location = location
        self.notifications = notifications
        self.save = save
        self.remindersChanged = remindersChanged
        showArabic = settings.showArabic
        currency = settings.currency
        asrTime = AsrTime(stored: settings.asrTime)
        quietHours = settings.quietHours != nil
        analyticsOptIn = settings.analyticsOptIn
        notesLock = settings.notesLockEnabled
        reminders = Dictionary(
            uniqueKeysWithValues: LoggedPrayer.allCases.map { ($0, settings.notificationsEnabled(for: $0)) }
        )
    }

    var method: PrayerCalculationMethod {
        profile.flatMap { PrayerCalculationMethod(rawValue: $0.calcMethod) } ?? .isna
    }

    var school: SchoolOfLaw {
        profile.flatMap { SchoolOfLaw(rawValue: $0.school) } ?? .unsure
    }

    var startPoint: PathProgress.StartPoint? {
        profile?.startPoint.flatMap(PathProgress.StartPoint.init(rawValue:))
    }

    /// The chosen city's name; nil for the phone's position or no place.
    var placeName: String? { profile?.placeName }

    /// True once a city or the phone's position is saved.
    var hasPlace: Bool { profile?.latitude != nil && profile?.longitude != nil }

    var isUsingDevice: Bool { profile?.locationMode == "device" }

    func reminder(_ prayer: LoggedPrayer) -> Bool { reminders[prayer] ?? false }

    func setMethod(_ method: PrayerCalculationMethod) async {
        await update(reschedule: true) { $0.calcMethod = method.rawValue }
    }

    func setSchool(_ school: SchoolOfLaw) async {
        await update(reschedule: true) { $0.school = school.rawValue }
    }

    func setStartPoint(_ startPoint: PathProgress.StartPoint) async {
        await update(reschedule: false) { $0.startPoint = startPoint.rawValue }
    }

    /// Turning one on while the system has not asked yet shows the reminders prompt instead.
    func setReminder(_ isOn: Bool, for prayer: LoggedPrayer) async {
        if isOn, await notifications.status() == .notDetermined {
            asksForNotifications = prayer
            return
        }
        store(isOn, for: prayer)
    }

    /// The prompt's "Turn on reminders": the system asks, and the reminder turns on only with a yes.
    func allowNotifications() async {
        guard let prayer = asksForNotifications else { return }
        asksForNotifications = nil
        if await notifications.request() == .allowed { store(true, for: prayer) }
    }

    /// The prompt's "Not now": the reminder stays off.
    func declineNotifications() { asksForNotifications = nil }

    private func store(_ isOn: Bool, for prayer: LoggedPrayer) {
        settings.setNotifications(isOn, for: prayer)
        reminders[prayer] = isOn
        remindersChanged()
    }

    func setAsrTime(_ choice: AsrTime) {
        settings.asrTime = choice == .followsSchool ? nil : choice.rawValue
        asrTime = choice
        remindersChanged()
    }

    /// Quiet hours on are 22:00 to 05:00 (QA NT-2's window): there are no words yet to choose other times (H-56).
    static let quietWindow = QuietHours(startMinute: 22 * 60, endMinute: 5 * 60)

    func setQuietHours(_ isOn: Bool) {
        settings.quietHours = isOn ? Self.quietWindow : nil
        quietHours = isOn
        remindersChanged()
    }

    func setAnalytics(_ isOn: Bool) {
        settings.analyticsOptIn = isOn
        analyticsOptIn = isOn
    }

    /// PRD §6.17: turning the lock on needs a successful Face ID or passcode check first. Turning it off needs one
    /// too, so a phone left unlocked cannot open the notes by switching the lock off (H-56).
    func setNotesLock(_ isOn: Bool, biometrics: any Biometrics, reason: String) async {
        guard isOn != notesLock else { return }
        guard await biometrics.authenticate(reason: reason) == .authenticated else { return }
        settings.notesLockEnabled = isOn
        notesLock = isOn
    }

    func setShowArabic(_ isOn: Bool) {
        settings.showArabic = isOn
        showArabic = isOn
    }

    /// nil follows the device region's currency (then CAD), as the zakah lesson does.
    func setCurrency(_ code: String?) {
        settings.currency = code
        currency = code
    }

    func choosePlace(_ place: PlaceResult) async {
        await update(reschedule: true) {
            $0.locationMode = "city"
            $0.placeName = place.name
            $0.latitude = place.latitude
            $0.longitude = place.longitude
            $0.timeZoneId = place.timeZoneId
        }
    }

    /// "Use my location": explain first when the system has not asked yet (docs/10 §2.2), else locate now.
    func useMyLocation() {
        switch location.authorization {
        case .notDetermined: asksForLocation = true
        case .whenInUse: Task { await locate(timeZone: .current) }
        case .denied, .restricted: locationDenied = true
        }
    }

    /// The explanation's continue action: the system asks, then the phone is located if allowed.
    func allowLocation(timeZone: TimeZone = .current) async {
        asksForLocation = false
        if await location.requestWhenInUseAuthorization() == .whenInUse {
            await locate(timeZone: timeZone)
        } else {
            locationDenied = true
        }
    }

    func declineLocation() {
        asksForLocation = false
    }

    /// The phone's position, already rounded to 2 dp by the provider, saved with no name.
    private func locate(timeZone: TimeZone) async {
        guard let fix = try? await location.currentLocation() else { return }
        await update(reschedule: true) {
            $0.locationMode = "device"
            $0.placeName = nil
            $0.latitude = fix.latitude
            $0.longitude = fix.longitude
            $0.timeZoneId = timeZone.identifier
        }
    }

    private func update(reschedule: Bool, _ change: (inout ProfileRecord) -> Void) async {
        guard var record = profile else { return }
        change(&record)
        profile = record
        await save(record)
        if reschedule { remindersChanged() }
    }
}
