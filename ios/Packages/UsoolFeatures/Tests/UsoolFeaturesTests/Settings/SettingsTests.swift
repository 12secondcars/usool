import Foundation
import Testing
import UsoolData
import UsoolDomain
import UsoolPlatform
@testable import UsoolFeatures

// G3-18, Settings (PRD 6.17, no frame): every change applies at once. Profile choices (place, method, school,
// starting point) are saved to the profile; small settings to the settings repository.

@MainActor
@Suite("Settings")
struct SettingsTests {
    nonisolated private static let created = Date(timeIntervalSince1970: 1_795_953_600)

    private final class Saved {
        var records: [ProfileRecord] = []
        var reminderChanges = 0
    }

    private struct Fixture {
        let model: SettingsModel
        let saved: Saved
        let settings: SettingsRepository
    }

    private func fixture(
        profile: ProfileRecord? = ProfileRecord(school: "maliki", locationMode: "none", createdAt: created),
        location: any LocationProviding = ScriptedLocationProvider(authorization: .notDetermined, results: []),
        notifications: NotificationAuthorization = .allowed, answer: NotificationAuthorization = .allowed
    ) -> Fixture {
        let saved = Saved()
        let settings = SettingsRepository(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let model = SettingsModel(
            profile: profile, settings: settings, location: location,
            notifications: ScriptedNotificationAuthorizer(current: notifications, answer: answer),
            save: { saved.records.append($0) }, remindersChanged: { saved.reminderChanges += 1 }
        )
        return Fixture(model: model, saved: saved, settings: settings)
    }

    @Test("Opens on the PRD's defaults: ISNA, Show Arabic on, every reminder off, the region's currency")
    func defaults() {
        let model = fixture().model
        #expect(model.method == .isna)
        #expect(model.school == .maliki)
        #expect(model.showArabic)
        #expect(LoggedPrayer.allCases.allSatisfy { !model.reminder($0) })
        #expect(model.currency == nil)
        #expect(model.placeName == nil)
    }

    @Test("A method, school or starting point is saved to the profile at once")
    func profileChoices() async {
        let fix = fixture()
        let (model, saved) = (fix.model, fix.saved)
        await model.setMethod(.muslimWorldLeague)
        await model.setSchool(.hanafi)
        await model.setStartPoint(.refresh)
        #expect(saved.records.last?.calcMethod == PrayerCalculationMethod.muslimWorldLeague.rawValue)
        #expect(saved.records.last?.school == "hanafi")
        #expect(saved.records.last?.startPoint == "refresh")
        #expect(model.method == .muslimWorldLeague && model.school == .hanafi && model.startPoint == .refresh)
    }

    @Test("Changing the method or school reschedules reminders; the starting point does not")
    func reschedules() async {
        let fix = fixture()
        let (model, saved) = (fix.model, fix.saved)
        await model.setMethod(.egyptian)
        await model.setSchool(.shafii)
        await model.setStartPoint(.months)
        #expect(saved.reminderChanges == 2)
    }

    @Test("A reminder, Show Arabic and the currency are saved to the settings")
    func smallSettings() async {
        let fix = fixture()
        let (model, saved, settings) = (fix.model, fix.saved, fix.settings)
        await model.setReminder(true, for: .fajr)
        model.setShowArabic(false)
        model.setCurrency("GBP")
        #expect(settings.notificationsEnabled(for: .fajr) && model.reminder(.fajr))
        #expect(!settings.showArabic && !model.showArabic)
        #expect(settings.currency == "GBP" && model.currency == "GBP")
        #expect(saved.reminderChanges == 1)
    }

    @Test("The first reminder turned on asks first; yes turns it on, not now leaves it off")
    func asksForNotifications() async {
        let fix = fixture(notifications: .notDetermined)
        await fix.model.setReminder(true, for: .asr)
        #expect(fix.model.asksForNotifications == .asr && !fix.model.reminder(.asr))
        fix.model.declineNotifications()
        #expect(fix.model.asksForNotifications == nil && !fix.model.reminder(.asr))
        await fix.model.setReminder(true, for: .asr)
        await fix.model.allowNotifications()
        #expect(fix.model.reminder(.asr) && fix.settings.notificationsEnabled(for: .asr))
        #expect(fix.saved.reminderChanges == 1)
    }

    @Test("A no to the system leaves the reminder off")
    func refusedNotifications() async {
        let fix = fixture(notifications: .notDetermined, answer: .denied)
        await fix.model.setReminder(true, for: .isha)
        await fix.model.allowNotifications()
        #expect(!fix.model.reminder(.isha) && !fix.settings.notificationsEnabled(for: .isha))
    }

    @Test("The ʿAsr time and quiet hours are saved and reschedule reminders")
    func asrAndQuietHours() {
        let fix = fixture()
        let (model, saved, settings) = (fix.model, fix.saved, fix.settings)
        #expect(model.asrTime == .followsSchool && !model.quietHours)
        model.setAsrTime(.hanafi)
        model.setQuietHours(true)
        #expect(settings.asrTime == "hanafi" && model.asrTime == .hanafi)
        // QA NT-2's window, 22:00 to 05:00, until there are words to choose another (H-56).
        #expect(settings.quietHours == QuietHours(startMinute: 22 * 60, endMinute: 5 * 60) && model.quietHours)
        model.setQuietHours(false)
        #expect(settings.quietHours == nil)
        #expect(saved.reminderChanges == 3)
    }

    @Test("Share anonymous usage is off until the user turns it on")
    func analytics() {
        let fix = fixture()
        #expect(!fix.model.analyticsOptIn)
        fix.model.setAnalytics(true)
        #expect(fix.settings.analyticsOptIn && fix.model.analyticsOptIn)
    }

    @Test("The notes lock turns on or off only after a successful Face ID or passcode check")
    func notesLock() async {
        let fix = fixture()
        let biometrics = ScriptedBiometrics(results: [.cancelled, .authenticated, .failed, .authenticated])
        await fix.model.setNotesLock(true, biometrics: biometrics, reason: "Unlock your private notes.")
        #expect(!fix.model.notesLock && !fix.settings.notesLockEnabled)
        await fix.model.setNotesLock(true, biometrics: biometrics, reason: "Unlock your private notes.")
        #expect(fix.model.notesLock && fix.settings.notesLockEnabled)
        await fix.model.setNotesLock(false, biometrics: biometrics, reason: "Unlock your private notes.")
        #expect(fix.model.notesLock)
        await fix.model.setNotesLock(false, biometrics: biometrics, reason: "Unlock your private notes.")
        #expect(!fix.model.notesLock && !fix.settings.notesLockEnabled)
    }

    @Test("A chosen city is saved with its coordinates and time zone")
    func city() async {
        let fix = fixture()
        let (model, saved) = (fix.model, fix.saved)
        await model.choosePlace(
            PlaceResult(name: "Ottawa", latitude: 45.4215, longitude: -75.6972, timeZoneId: "America/Toronto")
        )
        let record = saved.records.last
        #expect(record?.locationMode == "city" && record?.placeName == "Ottawa")
        #expect(record?.latitude == 45.4215 && record?.longitude == -75.6972)
        #expect(record?.timeZoneId == "America/Toronto")
        #expect(model.placeName == "Ottawa")
        #expect(saved.reminderChanges == 1)
    }

    @Test("Use my location asks first, then saves the phone's rounded position with no name")
    func device() async {
        let location = ScriptedLocationProvider(
            authorization: .notDetermined, answer: .whenInUse,
            results: [.success(RoundedCoordinate(latitude: 43.6532, longitude: -79.3832)!)]
        )
        let fix = fixture(location: location)
        let (model, saved) = (fix.model, fix.saved)
        model.useMyLocation()
        #expect(model.asksForLocation)
        await model.allowLocation(timeZone: TimeZone(identifier: "America/Toronto")!)
        let record = saved.records.last
        #expect(record?.locationMode == "device" && record?.placeName == nil)
        #expect(record?.latitude == 43.65 && record?.longitude == -79.38)
        #expect(!model.asksForLocation)
    }

    @Test("Declining location leaves the place as it was")
    func declined() async {
        let location = ScriptedLocationProvider(authorization: .notDetermined, answer: .denied, results: [])
        let fix = fixture(location: location)
        let (model, saved) = (fix.model, fix.saved)
        model.useMyLocation()
        await model.allowLocation(timeZone: .current)
        #expect(saved.records.isEmpty)
        #expect(model.locationDenied)
    }
}
