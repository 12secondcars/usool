import Foundation

/// One prayer reminder to schedule, as plain values. `UsoolPlatform` cannot see `UsoolDomain` (ST-5), so
/// `UsoolFeatures` builds these from `NotificationPlan.make`'s `PlannedNotification`s: `identifier` is the plan's
/// `id`, `fireAt` its `fireAt`, and the text is the String Catalog's `prayerBegun.title` and `prayerBegun.body`
/// (09 §7.6). No copy lives here.
public struct ReminderRequest: Hashable, Sendable {
    /// Must start with the scheduler's prefix (`"prayer."`, as the plan's ids do) to be scheduled.
    public let identifier: String
    public let title: String
    public let body: String
    /// The instant the prayer begins.
    public let fireAt: Date
    public let playsSound: Bool

    public init(identifier: String, title: String, body: String, fireAt: Date, playsSound: Bool) {
        self.identifier = identifier
        self.title = title
        self.body = body
        self.fireAt = fireAt
        self.playsSound = playsSound
    }
}

/// A reminder as it is handed to the notification centre: the request plus its calendar trigger and a signature
/// of everything that decides what fires and when.
///
/// The trigger is `fireAt` read on the device's own calendar and time zone, year to second, with that calendar and
/// zone set on the components. Apple documents neither whether `UNCalendarNotificationTrigger` reads the components'
/// `timeZone` nor their `calendar`; built this way both readings name the same instant, so either answer is right
/// while the device's zone and calendar stay as they were. If either changes, the signature changes and the next
/// apply (run on `NSSystemTimeZoneDidChange` and at the first open of each day) replaces every reminder.
public struct ScheduledReminder: Hashable, Sendable {
    public let identifier: String
    public let title: String
    public let body: String
    public let playsSound: Bool
    public let fireAt: Date
    public let trigger: DateComponents
    /// Stored with the request (`userInfo`) so a later apply can tell, without trusting how the system echoes date
    /// components back, whether a pending request is exactly this one.
    public let signature: String

    /// `calendar` is the device's current calendar, with its current time zone.
    public init(_ request: ReminderRequest, calendar: Calendar) {
        identifier = request.identifier
        title = request.title
        body = request.body
        playsSound = request.playsSound
        fireAt = request.fireAt
        trigger = calendar.dateComponents(
            [.calendar, .timeZone, .era, .year, .month, .day, .hour, .minute, .second], from: request.fireAt
        )
        let fields: [String] = [
            "v1", title, body, playsSound ? "sound" : "silent",
            "\(calendar.identifier)", calendar.timeZone.identifier,
        ] + [trigger.era, trigger.year, trigger.month, trigger.day, trigger.hour, trigger.minute, trigger.second]
            .map { $0.map(String.init) ?? "-" }
        // Each field carries its length, so no two different field lists can give the same text.
        signature = fields.map { "\($0.utf8.count):\($0)" }.joined()
    }
}

/// A request the notification centre reports as pending: its identifier, and the signature stored with it when
/// Usool added it (nil for anything else).
public struct PendingReminder: Hashable, Sendable {
    public let identifier: String
    public let signature: String?

    public init(identifier: String, signature: String?) {
        self.identifier = identifier
        self.signature = signature
    }
}
