import Foundation

/// Makes the pending prayer reminders match the plan, adding and removing only what changed (ARCHITECTURE §5.2).
///
/// `UsoolFeatures` calls `apply` on each trigger: the first open of the day, a place change, a method or school
/// change, a change to reminder settings, and `NSSystemTimeZoneDidChange` (also worth calling on
/// `NSLocale.currentLocaleDidChangeNotification`, since the trigger follows the device calendar). Calls run one at
/// a time, in the order they arrive, so two triggers at once cannot leave a mix of two plans or pass 60 pending.
/// It never asks for notification permission; `optedIn` is the user's own answer, passed in.
public actor NotificationScheduler {
    /// How many times the pending list is read back after a removal, waiting for it to land, before adding anyway.
    public static let removalChecks = 5

    private let center: any NotificationCenterProtocol
    private let identifierPrefix: String
    private var latest: Task<Void, Never>?

    /// `identifierPrefix` is the namespace managed; pending requests outside it are never touched.
    public init(center: any NotificationCenterProtocol, identifierPrefix: String = NotificationDiff.prayerPrefix) {
        self.center = center
        self.identifierPrefix = identifierPrefix
    }

    /// - Parameters:
    ///   - desired: the plan's reminders (`NotificationPlan.make`, at most 60), in any order.
    ///   - optedIn: true only when the user has said yes to reminders. False removes every prayer reminder.
    ///   - now: the current instant; reminders at or before it are never requested.
    ///   - calendar: the device's current calendar with its current time zone (`Calendar.current`).
    public func apply(
        _ desired: [ReminderRequest], optedIn: Bool, now: Date, calendar: Calendar
    ) async -> NotificationSchedulerOutcome {
        let previous = latest
        let run = Task {
            await previous?.value
            return await self.run(desired, optedIn: optedIn, now: now, calendar: calendar)
        }
        latest = Task { _ = await run.value }
        return await run.value
    }

    /// One apply, start to finish. Only ever entered after the previous one has finished (see `apply`).
    private nonisolated func run(
        _ desired: [ReminderRequest], optedIn: Bool, now: Date, calendar: Calendar
    ) async -> NotificationSchedulerOutcome {
        let pending = await center.pendingReminders()
        let diff = NotificationDiff.make(
            desired: desired, pending: pending, optedIn: optedIn, now: now, calendar: calendar,
            identifierPrefix: identifierPrefix
        )
        // Removals first, so the count never rises above what the diff allows on the way. Apple documents that
        // `removePendingNotificationRequests` runs asynchronously, so wait until the pending list no longer shows
        // them (at most `removalChecks` reads) before adding.
        if !diff.remove.isEmpty {
            await center.removePendingReminders(withIdentifiers: diff.remove)
            await waitForRemoval(of: Set(diff.remove))
        }
        var failed: [String] = []
        for reminder in diff.add {
            do {
                try await center.add(reminder)
            } catch {
                failed.append(reminder.identifier)
            }
        }
        return NotificationSchedulerOutcome(diff: diff, failed: failed)
    }

    /// Reads the pending list until none of `removed` is in it, pausing 20 ms between reads, at most
    /// `removalChecks` times. If they still show, the adds go ahead and the next apply removes them again.
    private nonisolated func waitForRemoval(of removed: Set<String>) async {
        for _ in 0..<Self.removalChecks {
            let pending = await center.pendingReminders()
            guard pending.contains(where: { removed.contains($0.identifier) }) else { return }
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }
}

/// What one `apply` did.
public struct NotificationSchedulerOutcome: Hashable, Sendable {
    public let diff: NotificationDiff
    /// Adds the centre refused (for example without authorization). The next apply tries them again.
    public let failed: [String]

    /// The prayer reminders now pending, earliest first: what `NotificationSchedule` rows should hold.
    public var scheduled: [ScheduledReminder] {
        let refused = Set(failed)
        return (diff.kept + diff.add.filter { !refused.contains($0.identifier) })
            .sorted { ($0.fireAt, $0.identifier) < ($1.fireAt, $1.identifier) }
    }
}
