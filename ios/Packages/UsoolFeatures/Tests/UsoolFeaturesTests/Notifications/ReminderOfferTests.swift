import Foundation
import Testing
import UsoolData
import UsoolPlatform
@testable import UsoolFeatures

// docs/10 §2.2 and §6: the reminders prompt shows once, in context, after the first prayer is marked or the guide is
// finished, whichever comes first, only while the system has not asked; a yes turns on all five. Never at launch.
@MainActor
@Suite("Reminder offer")
struct ReminderOfferTests {
    private final class Changes { var count = 0 }

    private struct Fixture {
        let offer: ReminderOffer
        let settings: SettingsRepository
        let changes: Changes
    }

    private func fixture(
        _ current: NotificationAuthorization, answer: NotificationAuthorization = .allowed
    ) -> Fixture {
        let settings = SettingsRepository(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let changes = Changes()
        let offer = ReminderOffer(
            settings: settings, authorizer: ScriptedNotificationAuthorizer(current: current, answer: answer),
            changed: { changes.count += 1 }
        )
        return Fixture(offer: offer, settings: settings, changes: changes)
    }

    @Test("The first marked prayer offers reminders; yes turns on all five")
    func offersOnce() async {
        let fix = fixture(.notDetermined)
        let (offer, settings, changes) = (fix.offer, fix.settings, fix.changes)
        #expect(!offer.isShowing)
        await offer.prayerMarked()
        #expect(offer.isShowing && settings.remindersOffered)
        await offer.allow()
        #expect(!offer.isShowing)
        #expect(LoggedPrayer.allCases.allSatisfy(settings.notificationsEnabled(for:)))
        #expect(changes.count == 1)
        await offer.prayerMarked()
        #expect(!offer.isShowing, "Never offered again on its own")
    }

    @Test("Not now, or a no to the system, turns nothing on")
    func declined() async {
        let fix = fixture(.notDetermined, answer: .denied)
        let (offer, settings) = (fix.offer, fix.settings)
        await offer.prayerMarked()
        await offer.allow()
        #expect(LoggedPrayer.allCases.allSatisfy { !settings.notificationsEnabled(for: $0) })
        let other = fixture(.notDetermined)
        let (later, laterSettings) = (other.offer, other.settings)
        await later.prayerMarked()
        later.decline()
        #expect(!later.isShowing && laterSettings.remindersOffered)
    }

    @Test("Finishing a guide offers reminders when no prayer has been marked yet, whichever comes first")
    func guideFinishedOffersOnce() async {
        let fix = fixture(.notDetermined)
        await fix.offer.guideFinished()
        #expect(fix.offer.isShowing && fix.settings.remindersOffered)
        fix.offer.decline()
        await fix.offer.prayerMarked()
        #expect(!fix.offer.isShowing, "The first marked prayer does not offer again")
        let other = fixture(.notDetermined)
        await other.offer.prayerMarked()
        other.offer.decline()
        await other.offer.guideFinished()
        #expect(!other.offer.isShowing, "Nor does the guide after a marked prayer")
        let answered = fixture(.allowed)
        await answered.offer.guideFinished()
        #expect(!answered.offer.isShowing, "Nor when the system has already asked")
    }

    @Test("Not offered when the system has already asked")
    func alreadyAnswered() async {
        let offer = fixture(.denied).offer
        await offer.prayerMarked()
        #expect(!offer.isShowing)
    }
}
