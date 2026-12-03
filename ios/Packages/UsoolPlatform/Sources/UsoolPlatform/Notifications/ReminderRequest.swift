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
/// The trigger is `fireAt` read on the device's own calendar and time zone, era to second, with that calendar and
/// zone set on the components. Apple documents neither whether `UNCalendarNotificationTrigger` reads the components'
/// `timeZone` nor their `calendar`, nor which time it picks when a wall-clock time happens twice or not at all; it
/// says only that a `DateComponents` time zone "is interpreted in the context of the calendar in which it is used".
/// Built this way both readings name the same instant, so either answer is right while the device's zone and
/// calendar stay as they were. If either changes, the signature changes and the next apply (run on
/// `NSSystemTimeZoneDidChange` and at the first open of each day) replaces every reminder.
///
/// One exception. When clocks go back an hour happens twice, and a zone name with no offset names only its first
/// pass: the trigger reads it that way, with or without the zone set (observed on macOS and the iOS 26.5
/// simulator), so a reminder in the second pass would fire an hour early. For such an instant the components are
/// taken in the same calendar at the fixed offset of that instant (`TimeZone(secondsFromGMT:)`, which Apple
/// documents as never having daylight saving), where the time happens once; the trigger honours the components'
/// zone, so it fires at the instant (NT-5). A time the spring change skips is never needed: every instant has a
/// wall-clock reading that exists.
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
        let reading = Self.calendar(naming: request.fireAt, from: calendar)
        trigger = reading.dateComponents(Self.units, from: request.fireAt)
        // The trigger's own zone: the device's, or the fixed offset that names a second pass.
        let fields: [String] = [
            "v1", title, body, playsSound ? "sound" : "silent",
            "\(calendar.identifier)", reading.timeZone.identifier,
        ] + [trigger.era, trigger.year, trigger.month, trigger.day, trigger.hour, trigger.minute, trigger.second]
            .map { $0.map(String.init) ?? "-" }
        // Each field carries its length, so no two different field lists can give the same text.
        signature = fields.map { "\($0.utf8.count):\($0)" }.joined()
    }

    private static let units: Set<Calendar.Component> = [
        .calendar, .timeZone, .era, .year, .month, .day, .hour, .minute, .second,
    ]

    /// The calendar whose wall clock names `instant` and nothing else: `calendar` itself, unless its wall-clock
    /// reading of `instant`, read back, gives another instant (the second pass of a repeated hour); then the same
    /// calendar at the fixed offset of `instant`.
    static func calendar(naming instant: Date, from calendar: Calendar) -> Calendar {
        // Under a second apart is the same instant: the components stop at whole seconds. Every real zone's offset
        // is one `TimeZone(secondsFromGMT:)` accepts (±18 hours); were it not, the device's zone would be kept.
        guard let named = calendar.date(from: calendar.dateComponents(units, from: instant)),
              abs(named.timeIntervalSince(instant)) >= 1,
              let zone = TimeZone(secondsFromGMT: calendar.timeZone.secondsFromGMT(for: instant)) else {
            return calendar
        }
        var fixed = calendar
        fixed.timeZone = zone
        return fixed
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
