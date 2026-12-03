import Foundation
import UserNotifications

/// `UNUserNotificationCenter` behind `NotificationCenterProtocol`. A thin wrapper: every decision is in
/// `NotificationDiff`, tested with `RecordingNotificationCenter`. Holds nothing, so it is `Sendable` without
/// exceptions; Apple allows the shared centre to be used from any thread.
public struct LiveNotificationCenter: NotificationCenterProtocol {
    /// The `userInfo` key holding `ScheduledReminder.signature`. Nothing else is stored with a request.
    static let signatureKey = "usool.signature"

    public init() {}

    public func pendingReminders() async -> [PendingReminder] {
        await UNUserNotificationCenter.current().pendingNotificationRequests().map { request in
            PendingReminder(identifier: request.identifier,
                            signature: request.content.userInfo[Self.signatureKey] as? String)
        }
    }

    public func add(_ reminder: ScheduledReminder) async throws {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = reminder.playsSound ? .default : nil
        content.userInfo = [Self.signatureKey: reminder.signature]
        let trigger = UNCalendarNotificationTrigger(dateMatching: reminder.trigger, repeats: false)
        let request = UNNotificationRequest(identifier: reminder.identifier, content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
    }

    public func removePendingReminders(withIdentifiers identifiers: [String]) async {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
