import Foundation
import UserNotifications

/// Whether prayer reminders may be shown.
public enum NotificationAuthorization: Hashable, Sendable {
    case notDetermined
    /// Authorized, provisional or ephemeral: reminders can be delivered.
    case allowed
    case denied
}

/// The notification permission (G3-20, docs/10 §2.2). Usool asks only from the reminders prompt, in context, never
/// at launch.
public protocol NotificationAuthorizing: Sendable {
    func status() async -> NotificationAuthorization
    /// Shows the system question while the user has not answered yet, then returns the answer. Only the reminders
    /// prompt calls this.
    func request() async -> NotificationAuthorization
}

/// `UNUserNotificationCenter`'s permission: alerts and sound, no badges.
public struct LiveNotificationAuthorizer: NotificationAuthorizing {
    public init() {}

    public func status() async -> NotificationAuthorization {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .authorized, .provisional, .ephemeral: return .allowed
        case .denied: return .denied
        @unknown default: return .denied
        }
    }

    public func request() async -> NotificationAuthorization {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        return await status()
    }
}

/// Answers from a script: for tests, previews and the UI tests (`-usool-notifications`).
public actor ScriptedNotificationAuthorizer: NotificationAuthorizing {
    public private(set) var current: NotificationAuthorization
    public private(set) var requests = 0
    private let answer: NotificationAuthorization

    /// `answer` is what the user says if asked while `current` is `notDetermined`.
    public init(current: NotificationAuthorization, answer: NotificationAuthorization = .allowed) {
        self.current = current
        self.answer = answer
    }

    public func status() async -> NotificationAuthorization { current }

    public func request() async -> NotificationAuthorization {
        requests += 1
        if current == .notDetermined { current = answer }
        return current
    }
}
