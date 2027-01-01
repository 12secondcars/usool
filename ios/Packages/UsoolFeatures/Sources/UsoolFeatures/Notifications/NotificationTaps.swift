import Foundation
import UsoolPlatform
import UserNotifications

/// Sends a tap on a prayer reminder to Today (G3-20), and shows a reminder that arrives while Usool is open as a
/// banner. `UsoolApp` makes it the notification centre's delegate at launch, as Apple asks, so a tap that opened
/// the app is not missed; the root says where a tap goes once the tabs can show, and a tap before that waits.
@MainActor
public final class NotificationTaps: NSObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationTaps()

    private var pending = false
    var onTap: (() -> Void)? {
        didSet {
            guard pending, let onTap else { return }
            pending = false
            onTap()
        }
    }

    /// A tap on a reminder this app scheduled. Others (none yet) are left alone.
    func tapped(identifier: String) {
        guard identifier.hasPrefix(NotificationDiff.prayerPrefix) else { return }
        if let onTap { onTap() } else { pending = true }
    }

    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let identifier = response.notification.request.identifier
        await tapped(identifier: identifier)
    }

    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
