import Foundation
import SwiftUI
import UsoolData
import UsoolUI

/// Today's "Use my location" (docs/10 §2.2, E2E-1): the explanation first, then the system's question, then the
/// phone's rounded position is saved and Today shows the times. Not now, or a no, goes to the city search.
extension AppRootView {
    func saveProfile(_ record: ProfileRecord, session: AppSession) async {
        try? await session.profiles.save(record)
        self.session?.profile = record
    }

    func askForLocation(session: AppSession) {
        guard let location else { return }
        let model = SettingsModel(
            profile: profile(of: session), settings: session.settings, location: location,
            notifications: session.notificationAuthorizer,
            save: { await saveProfile($0, session: session) },
            remindersChanged: { Task { await refreshReminders(session: session) } }
        )
        model.useMyLocation()
        if model.asksForLocation {
            locationAsk = model
        } else if model.locationDenied {
            navigator.open(.settings(section: .prayerTimes))
        }
    }

    var askingLocation: Binding<Bool> {
        Binding(get: { locationAsk != nil }, set: { if !$0 { locationAsk = nil } })
    }

    var locationPrompt: some View {
        PermissionPrompt(
            kind: .location, title: "\(copy("permissions.location.title"))",
            message: "\(copy("permissions.location.body"))",
            continueAction: StateAction(title: "\(copy("permissions.location.allow"))") {
                guard let model = locationAsk else { return }
                locationAsk = nil
                Task {
                    await model.allowLocation()
                    if model.locationDenied { navigator.open(.settings(section: .prayerTimes)) }
                }
            },
            notNowAction: StateAction(title: "\(copy("permissions.location.city"))") {
                locationAsk = nil
                navigator.open(.settings(section: .prayerTimes))
            }
        )
        .presentationDetents([.large])
    }
}
