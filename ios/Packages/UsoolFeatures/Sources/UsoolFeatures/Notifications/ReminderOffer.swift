import Foundation
import Observation
import UsoolData
import UsoolPlatform

/// The reminders prompt in context (docs/10 §2.2): after the first prayer the user marks or the guide they finish,
/// whichever comes first, once, and only while the system has not asked yet. "Turn on reminders" lets the system
/// ask; a yes turns on all five (docs/10 §6), then `changed` reschedules. "Not now" leaves them off; Settings can
/// turn them on later.
@MainActor
@Observable
final class ReminderOffer {
    private(set) var isShowing = false
    private let settings: SettingsRepository
    private let authorizer: any NotificationAuthorizing
    private let changed: () async -> Void

    init(settings: SettingsRepository, authorizer: any NotificationAuthorizing, changed: @escaping () async -> Void) {
        self.settings = settings
        self.authorizer = authorizer
        self.changed = changed
    }

    func prayerMarked() async { await offer() }

    /// The guide's Finish (docs/10 §2.2: "finishes the Wudu guide", whichever comes first with the first prayer).
    func guideFinished() async { await offer() }

    private func offer() async {
        guard !settings.remindersOffered, await authorizer.status() == .notDetermined else { return }
        settings.remindersOffered = true
        isShowing = true
    }

    func allow() async {
        isShowing = false
        guard await authorizer.request() == .allowed else { return }
        for prayer in LoggedPrayer.allCases { settings.setNotifications(true, for: prayer) }
        await changed()
    }

    func decline() { isShowing = false }
}
