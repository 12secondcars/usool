import Foundation

/// What to change so the pending prayer reminders match the wanted ones, touching nothing else (ARCHITECTURE §5.2).
/// Pure: no notification centre, no clock but `now`.
public struct NotificationDiff: Hashable, Sendable {
    /// iOS keeps at most 64 pending local notifications per app (CLAUDE.md).
    public static let systemLimit = 64
    /// 12 days × 5 prayers (CLAUDE.md, PRD §7.2). Never more than this many prayer reminders are pending.
    public static let maxPending = 60
    /// The start of every prayer reminder's identifier (`NotificationPlan`'s ids are `prayer.<date>.<name>.<time>`).
    public static let prayerPrefix = "prayer."

    /// Pending prayer reminders that are no longer wanted.
    public let remove: [String]
    /// Wanted reminders that are not pending exactly as they are, earliest first. Adding a request with a pending
    /// identifier replaces it (UNNotificationRequest docs), so a changed reminder is only added, never removed.
    public let add: [ScheduledReminder]
    /// Wanted reminders already pending exactly as they are, earliest first: left alone.
    public let kept: [ScheduledReminder]
    /// Wanted reminders that will not be scheduled, and why, earliest first.
    public let skipped: [Skipped]

    public struct Skipped: Hashable, Sendable {
        public let identifier: String
        public let reason: Reason
    }

    public enum Reason: Hashable, Sendable {
        /// The user has not opted in to reminders.
        case remindersOff
        /// The identifier is not a prayer reminder's, so a later apply could not manage it.
        case outsideNamespace
        /// At or before `now`.
        case inThePast
        /// Another wanted reminder has the same identifier and an earlier (or the same) time.
        case duplicate
        /// Past the earliest `maxPending`, or past the room iOS's limit leaves beside other notifications.
        case overLimit
    }

    /// - Parameters:
    ///   - desired: the reminders wanted, in any order.
    ///   - pending: everything the centre reports as pending, prayer reminders or not.
    ///   - optedIn: the user's own yes to reminders. When false nothing is added and every prayer reminder goes.
    ///   - calendar: the device's current calendar and time zone, for the triggers.
    ///   - identifierPrefix: the namespace this diff manages; pending requests outside it are never touched.
    public static func make(
        desired: [ReminderRequest],
        pending: [PendingReminder],
        optedIn: Bool,
        now: Date,
        calendar: Calendar,
        identifierPrefix: String = prayerPrefix
    ) -> NotificationDiff {
        let ours = pending.filter { $0.identifier.hasPrefix(identifierPrefix) }
        let room = max(0, min(maxPending, systemLimit - (pending.count - ours.count)))
        var wanted: [ScheduledReminder] = []
        var skipped: [Skipped] = []
        var seen: Set<String> = []
        let ordered = desired.sorted { ($0.fireAt, $0.identifier) < ($1.fireAt, $1.identifier) }
        for request in ordered {
            let reason: Reason? = if !optedIn {
                .remindersOff
            } else if !request.identifier.hasPrefix(identifierPrefix) {
                .outsideNamespace
            } else if request.fireAt <= now {
                .inThePast
            } else if seen.contains(request.identifier) {
                .duplicate
            } else if wanted.count >= room {
                .overLimit
            } else {
                nil
            }
            if let reason {
                skipped.append(Skipped(identifier: request.identifier, reason: reason))
            } else {
                seen.insert(request.identifier)
                wanted.append(ScheduledReminder(request, calendar: calendar))
            }
        }
        var pendingSignatures: [String: String] = [:]
        for reminder in ours {
            pendingSignatures[reminder.identifier] = reminder.signature ?? ""
        }
        let isPending = { (reminder: ScheduledReminder) in
            pendingSignatures[reminder.identifier] == reminder.signature
        }
        return NotificationDiff(
            remove: Set(ours.map(\.identifier)).subtracting(seen).sorted(),
            add: wanted.filter { !isPending($0) },
            kept: wanted.filter(isPending),
            skipped: skipped
        )
    }
}
