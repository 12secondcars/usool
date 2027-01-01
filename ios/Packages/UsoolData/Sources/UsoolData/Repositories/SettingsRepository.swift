import Foundation

/// Do-not-disturb window for prayer notifications, in minutes after local midnight.
public struct QuietHours: Sendable, Equatable {
    public var startMinute: Int
    public var endMinute: Int

    public init(startMinute: Int, endMinute: Int) {
        self.startMinute = startMinute
        self.endMinute = endMinute
    }
}

/// Small settings in `UserDefaults`, under the same keys the views' `@AppStorage` uses (PRD §5.2).
/// Every default is the one in the PRD; a notification is never on until the user turns it on.
///
/// `@unchecked Sendable`: `UserDefaults` is documented as thread safe.
public final class SettingsRepository: @unchecked Sendable {
    public enum Key {
        public static let showArabic = "showArabic"
        public static let analyticsOptIn = "analyticsOptIn"
        public static let notesLockEnabled = "notesLockEnabled"
        public static let firstPrayerCelebrated = "firstPrayerCelebrated"
        public static let essentialsCardShown = "essentialsCardShown"
        public static let pathFilter = "pathFilter"
        public static let currency = "currency"
        public static let quietHoursStart = "quietHoursStart"
        public static let quietHoursEnd = "quietHoursEnd"
        public static let asrTime = "asrTime"
        public static let remindersOffered = "remindersOffered"
        public static let partnerSlug = "partnerSlug"

        public static func notifications(_ prayer: LoggedPrayer) -> String {
            "notifications.\(prayer.rawValue)"
        }

        /// Every key except `analyticsOptIn`: what Reset progress clears.
        static var resettable: [String] {
            [
                showArabic, notesLockEnabled, firstPrayerCelebrated, essentialsCardShown, pathFilter, currency,
                quietHoursStart, quietHoursEnd, asrTime, remindersOffered, partnerSlug,
            ] + LoggedPrayer.allCases.map(notifications)
        }
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var showArabic: Bool {
        get { bool(Key.showArabic, default: true) }
        set { defaults.set(newValue, forKey: Key.showArabic) }
    }

    /// Opt-in. Off until the user says yes.
    public var analyticsOptIn: Bool {
        get { bool(Key.analyticsOptIn, default: false) }
        set { defaults.set(newValue, forKey: Key.analyticsOptIn) }
    }

    public var notesLockEnabled: Bool {
        get { bool(Key.notesLockEnabled, default: false) }
        set { defaults.set(newValue, forKey: Key.notesLockEnabled) }
    }

    public var firstPrayerCelebrated: Bool {
        get { bool(Key.firstPrayerCelebrated, default: false) }
        set { defaults.set(newValue, forKey: Key.firstPrayerCelebrated) }
    }

    public var essentialsCardShown: Bool {
        get { bool(Key.essentialsCardShown, default: false) }
        set { defaults.set(newValue, forKey: Key.essentialsCardShown) }
    }

    /// The Path filter. Defaults to Essentials.
    public var pathFilter: String {
        get { defaults.string(forKey: Key.pathFilter) ?? "essentials" }
        set { defaults.set(newValue, forKey: Key.pathFilter) }
    }

    /// An ISO currency code the user chose; nil means follow the device region (then CAD).
    public var currency: String? {
        get { defaults.string(forKey: Key.currency) }
        set { defaults.set(newValue, forKey: Key.currency) }
    }

    /// Settings' ʿAsr time (`AsrTime` raw value); nil follows the school of law.
    public var asrTime: String? {
        get { defaults.string(forKey: Key.asrTime) }
        set { defaults.set(newValue, forKey: Key.asrTime) }
    }

    /// The partner a partner link set (PRD §4.2, G3-21): its slug only, never anything about the user.
    public var partnerSlug: String? {
        get { defaults.string(forKey: Key.partnerSlug) }
        set { defaults.set(newValue, forKey: Key.partnerSlug) }
    }

    /// True once the reminders prompt has been shown (docs/10 §2.2): it is offered once, never again on its own.
    public var remindersOffered: Bool {
        get { bool(Key.remindersOffered, default: false) }
        set { defaults.set(newValue, forKey: Key.remindersOffered) }
    }

    public func notificationsEnabled(for prayer: LoggedPrayer) -> Bool {
        bool(Key.notifications(prayer), default: false)
    }

    public func setNotifications(_ enabled: Bool, for prayer: LoggedPrayer) {
        defaults.set(enabled, forKey: Key.notifications(prayer))
    }

    /// nil means quiet hours are off.
    public var quietHours: QuietHours? {
        get {
            guard let start = defaults.object(forKey: Key.quietHoursStart) as? Int,
                  let end = defaults.object(forKey: Key.quietHoursEnd) as? Int else { return nil }
            return QuietHours(startMinute: start, endMinute: end)
        }
        set {
            if let newValue {
                defaults.set(newValue.startMinute, forKey: Key.quietHoursStart)
                defaults.set(newValue.endMinute, forKey: Key.quietHoursEnd)
            } else {
                defaults.removeObject(forKey: Key.quietHoursStart)
                defaults.removeObject(forKey: Key.quietHoursEnd)
            }
        }
    }

    /// Returns every setting to its default except `analyticsOptIn`, which is the user's own privacy choice.
    public func resetAllExceptAnalyticsChoice() {
        for key in Key.resettable {
            defaults.removeObject(forKey: key)
        }
    }

    private func bool(_ key: String, default fallback: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
    }
}
