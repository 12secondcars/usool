import Foundation
import Testing
@testable import UsoolPlatform

/// Apple documents that `removePendingNotificationRequests(withIdentifiers:)` "executes asynchronously, removing the
/// pending notification requests on a secondary thread", so a removal may not have landed when the adds that follow
/// it arrive. The scheduler reads the pending list back until the removed requests are gone before it adds.
@Suite("G1-09 removals have landed before anything is added")
struct RemovalOrderTests {
    func replaceTorontoWithVancouver(on center: RecordingNotificationCenter) async -> [String] {
        let scheduler = NotificationScheduler(center: center)
        _ = await scheduler.apply(Reminders.sixty(at: Reminders.torontoPlace), optedIn: true, now: Reminders.now,
                                  calendar: Reminders.toronto)
        await center.resetCalls()
        let vancouver = Reminders.sixty(at: Reminders.vancouverPlace)
        _ = await scheduler.apply(vancouver, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        return vancouver.map(\.identifier)
    }

    /// Reads of the pending list between the removal and the first add.
    func readsBeforeFirstAdd(_ calls: [RecordingNotificationCenter.Call]) -> Int? {
        guard let remove = calls.firstIndex(where: { if case .remove = $0 { true } else { false } }),
              let add = calls.firstIndex(where: { if case .add = $0 { true } else { false } }) else { return nil }
        return calls[remove..<add].filter { $0 == .pending }.count
    }

    @Test("NT-4 a removal the centre applies late has landed before the first add: never more than 60 pending",
          arguments: [1, 2, 3])
    func lateRemoval(readsLate: Int) async {
        let center = RecordingNotificationCenter(removalsLandAfterReads: readsLate)
        let vancouver = await replaceTorontoWithVancouver(on: center)
        #expect(await center.peakPendingCount == 60)
        #expect(await center.pendingIdentifiers == Set(vancouver))
        #expect(readsBeforeFirstAdd(await center.calls) == readsLate)
        #expect(Reminders.adds(await center.calls) == vancouver)
    }

    @Test("A removal that lands at once costs one read back")
    func prompt() async {
        let center = RecordingNotificationCenter()
        _ = await replaceTorontoWithVancouver(on: center)
        #expect(readsBeforeFirstAdd(await center.calls) == 1)
    }

    @Test("A removal that never shows does not stop the adds: after a bounded number of reads they go in")
    func removalNeverShows() async {
        let center = RecordingNotificationCenter(removalsLandAfterReads: 1_000)
        let vancouver = await replaceTorontoWithVancouver(on: center)
        let calls = await center.calls
        #expect(readsBeforeFirstAdd(calls) == NotificationScheduler.removalChecks)
        #expect(Reminders.adds(calls) == vancouver)
    }

    @Test("NT-3 nothing to remove: no read back, a single read in all")
    func nothingToRemove() async {
        let center = RecordingNotificationCenter(removalsLandAfterReads: 2)
        let scheduler = NotificationScheduler(center: center)
        let plan = Reminders.sixty(at: Reminders.torontoPlace)
        _ = await scheduler.apply(plan, optedIn: true, now: Reminders.now, calendar: Reminders.toronto)
        #expect(await center.calls.filter { $0 == .pending }.count == 1)
    }
}
