import Foundation

/// The three `UNUserNotificationCenter` calls the scheduler needs, and no others. There is deliberately no way to
/// ask for authorization here: only the reminders prompt does that (G3-20, PRD §7.2).
public protocol NotificationCenterProtocol: Sendable {
    /// Everything pending for this app.
    func pendingReminders() async -> [PendingReminder]
    /// Schedules a reminder, replacing any pending request with the same identifier.
    func add(_ reminder: ScheduledReminder) async throws
    func removePendingReminders(withIdentifiers identifiers: [String]) async
}

/// A notification centre in memory that records every call, for tests in this package and in `UsoolFeatures`.
public actor RecordingNotificationCenter: NotificationCenterProtocol {
    public enum Call: Hashable, Sendable {
        case pending
        case add(String)
        case remove([String])
    }

    public struct Refused: Error {}

    public private(set) var calls: [Call] = []
    /// The most requests ever pending at once, foreign ones included.
    public private(set) var peakPendingCount = 0
    private var reminders: [String: ScheduledReminder] = [:]
    private var foreign: Set<String>
    private var failing: Set<String>
    private let yieldsBetweenCalls: Bool

    /// - Parameters:
    ///   - foreignIdentifiers: requests already pending that this app did not add through the scheduler.
    ///   - failingIdentifiers: adds that are refused (as iOS refuses them without authorization).
    ///   - yieldsBetweenCalls: suspend inside every call, so overlapping applies would interleave.
    public init(foreignIdentifiers: Set<String> = [], failingIdentifiers: Set<String> = [],
                yieldsBetweenCalls: Bool = false) {
        foreign = foreignIdentifiers
        failing = failingIdentifiers
        self.yieldsBetweenCalls = yieldsBetweenCalls
        peakPendingCount = foreignIdentifiers.count
    }

    public var pendingIdentifiers: Set<String> {
        foreign.union(reminders.keys)
    }

    /// The reminders added through the scheduler and still pending, earliest first.
    public var scheduled: [ScheduledReminder] {
        reminders.values.sorted { ($0.fireAt, $0.identifier) < ($1.fireAt, $1.identifier) }
    }

    public func resetCalls() {
        calls = []
    }

    public func stopFailing() {
        failing = []
    }

    /// Delivers every reminder due at or before `instant`, as iOS does: it is no longer pending.
    public func deliver(through instant: Date) {
        reminders = reminders.filter { $0.value.fireAt > instant }
    }

    public func pendingReminders() async -> [PendingReminder] {
        calls.append(.pending)
        await pause()
        return foreign.map { PendingReminder(identifier: $0, signature: nil) }
            + reminders.values.map { PendingReminder(identifier: $0.identifier, signature: $0.signature) }
    }

    public func add(_ reminder: ScheduledReminder) async throws {
        calls.append(.add(reminder.identifier))
        await pause()
        guard !failing.contains(reminder.identifier) else { throw Refused() }
        foreign.remove(reminder.identifier)
        reminders[reminder.identifier] = reminder
        peakPendingCount = max(peakPendingCount, pendingIdentifiers.count)
    }

    public func removePendingReminders(withIdentifiers identifiers: [String]) async {
        calls.append(.remove(identifiers))
        await pause()
        for identifier in identifiers {
            reminders[identifier] = nil
            foreign.remove(identifier)
        }
    }

    private func pause() async {
        if yieldsBetweenCalls {
            await Task.yield()
        }
    }
}
