import Foundation
import SwiftUI
import UsoolData
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// Settings, and the prayer reminders its changes reschedule (G3-18 to G3-20).
extension AppRootView {
    /// Settings: profile choices are saved and shown at once; Reset clears everything and starts Welcome again.
    func settingsView(
        section: SettingsSection?, session: AppSession, location: any LocationProviding, places: any PlaceSearching
    ) -> some View {
        SettingsView(
            model: SettingsModel(
                profile: profile(of: session), settings: session.settings, location: location,
                notifications: session.notificationAuthorizer,
                save: { await saveProfile($0, session: session) },
                remindersChanged: { Task { await refreshReminders(session: session) } }
            ),
            places: PlaceSearchModel(search: places), content: SettingsContent(copy: copy), section: section,
            device: SettingsView.Device(biometrics: biometrics, version: session.appVersion),
            actions: SettingsView.Actions(
                back: { navigator.back() },
                replayTour: { root.replayTour(startPoint: startPoint(of: session) ?? .new) },
                exportData: { await SettingsExport.write(session.container) },
                reset: { await resetProgress(session: session) }
            )
        )
    }

    /// DB-5: every model and setting except the analytics choice is deleted, then Welcome starts again.
    private func resetProgress(session: AppSession) async {
        try? await DataResetter(container: session.container, settings: session.settings).resetProgress()
        self.session?.profile = nil
        await refreshReminders(session: session)
        for tab in UsoolTab.allCases { navigator.setPath([], for: tab) }
        navigator.select(.today)
        root.progressReset()
    }

    var offeringReminders: Binding<Bool> {
        Binding(get: { reminderOffer?.isShowing ?? false }, set: { if !$0 { reminderOffer?.decline() } })
    }

    /// The reminders prompt (docs/10 §2.2): "A gentle reminder at each prayer?", Turn on reminders or Not now.
    var reminderPrompt: some View {
        PermissionPrompt(
            kind: .notifications, title: "\(copy("permissions.notifications.title"))",
            message: "\(copy("permissions.notifications.body"))",
            continueAction: StateAction(title: "\(copy("permissions.notifications.allow"))") {
                Task { await reminderOffer?.allow() }
            },
            notNowAction: StateAction(title: "\(copy("permissions.notifications.later"))") {
                reminderOffer?.decline()
            }
        )
        .presentationDetents([.large])
    }

    /// A tap on a prayer reminder: Today, at the top of its stack (G3-20).
    func showToday() {
        navigator.setPath([], for: .today)
        navigator.select(.today)
    }

    /// Makes the pending reminders match the settings now (PRD §7.2): at launch, on return to the app, on a time
    /// zone change, after each Settings change and after Reset. Never asks for permission.
    func refreshReminders(session: AppSession) async {
        let reminders = PrayerReminders(
            scheduler: session.notifications, authorizer: session.notificationAuthorizer,
            settings: session.settings, loader: session.prayerTimes, copy: copy, now: startup.now
        )
        await reminders.refresh(profile: profile(of: session), school: prayerSchool(of: session))
    }
}
