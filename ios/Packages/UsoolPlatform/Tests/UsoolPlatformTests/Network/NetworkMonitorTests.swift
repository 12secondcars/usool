import Foundation
import Synchronization
import Testing
@testable import UsoolPlatform

/// A path source the test drives by hand and whose start and cancel calls it counts.
final class FakePathSource: PathSource {
    private struct State {
        var starts = 0
        var cancels = 0
        var handler: (@Sendable (NetworkStatus) -> Void)?
    }

    private let state = Mutex(State())
    var starts: Int { state.withLock { $0.starts } }
    var cancels: Int { state.withLock { $0.cancels } }

    func start(queue: DispatchQueue, onChange: @escaping @Sendable (NetworkStatus) -> Void) {
        state.withLock {
            $0.starts += 1
            $0.handler = onChange
        }
    }

    func cancel() {
        state.withLock {
            $0.cancels += 1
            $0.handler = nil
        }
    }

    func emit(_ status: NetworkStatus) {
        let handler = state.withLock { $0.handler }
        handler?(status)
    }
}

/// Lets queued main-actor hops run, up to a generous bound, so a test never hangs.
@MainActor
func eventually(_ condition: @MainActor () -> Bool) async -> Bool {
    for _ in 0..<500 {
        if condition() { return true }
        await Task.yield()
    }
    return condition()
}

@Suite("G2-23 NetworkMonitor")
@MainActor
struct NetworkMonitorTests {
    @Test("Scripted monitor: online to offline to online reaches every reader, in order")
    func scriptedTransitions() async {
        let monitor = ScriptedNetworkMonitor()
        #expect(monitor.status == .online)
        var iterator = monitor.statuses().makeAsyncIterator()
        #expect(await iterator.next() == .online)
        monitor.setStatus(.offline)
        #expect(monitor.status == .offline)
        #expect(await iterator.next() == .offline)
        monitor.setStatus(.online)
        #expect(await iterator.next() == .online)
    }

    @Test("Scripted monitor: setting the same status again does not repeat it")
    func scriptedNoRepeat() async {
        let monitor = ScriptedNetworkMonitor()
        var iterator = monitor.statuses().makeAsyncIterator()
        _ = await iterator.next()
        monitor.setStatus(.online)
        monitor.setStatus(.offline)
        #expect(await iterator.next() == .offline)
    }

    @Test("Path status mapping: only a satisfied path is online")
    func mapping() {
        #expect(NetworkStatus(pathSatisfied: true) == .online)
        #expect(NetworkStatus(pathSatisfied: false) == .offline)
    }

    @Test("Live monitor: online until the first path arrives, and nothing starts before someone reads")
    func liveStartsOnlyOnRead() {
        let source = FakePathSource()
        let monitor = LiveNetworkMonitor(makeSource: { source })
        #expect(monitor.status == .online)
        #expect(source.starts == 0)
    }

    @Test("Live monitor: starts one source on the first reader, follows paths, cancels after the last reader ends")
    func liveStartsAndStops() async {
        let source = FakePathSource()
        let monitor = LiveNetworkMonitor(makeSource: { source })
        let seen = Mutex<[NetworkStatus]>([])
        let first = Task { @MainActor in
            for await status in monitor.statuses() { seen.withLock { $0.append(status) } }
        }
        let second = Task { @MainActor in
            for await _ in monitor.statuses() {}
        }
        #expect(await eventually { source.starts == 1 })
        source.emit(.offline)
        #expect(await eventually { monitor.status == .offline })
        source.emit(.online)
        #expect(await eventually { monitor.status == .online })
        #expect(await eventually { seen.withLock { $0 } == [.online, .offline, .online] })

        first.cancel()
        _ = await first.value
        for _ in 0..<20 { await Task.yield() }
        #expect(source.cancels == 0, "one reader is still reading")
        second.cancel()
        _ = await second.value
        #expect(await eventually { source.cancels == 1 })
        #expect(source.starts == 1)
    }

    @Test("Live monitor: when the last reader leaves, a stale offline status goes back to online")
    func liveResetsStatusWhenSourceStops() async {
        let source = FakePathSource()
        let monitor = LiveNetworkMonitor(makeSource: { source })
        let reader = Task { @MainActor in for await _ in monitor.statuses() {} }
        #expect(await eventually { source.starts == 1 })
        source.emit(.offline)
        #expect(await eventually { monitor.status == .offline })
        reader.cancel()
        #expect(await eventually { source.cancels == 1 })
        #expect(monitor.status == .online, "nobody is watching, so the old value is no longer known")
    }

    @Test("Live monitor: reading again after everyone left starts a fresh source")
    func liveRestarts() async {
        let sources = [FakePathSource(), FakePathSource()]
        let made = Mutex(0)
        let monitor = LiveNetworkMonitor(makeSource: {
            let index = made.withLock { value -> Int in
                defer { value += 1 }
                return value
            }
            return sources[index]
        })
        let reader = Task { @MainActor in for await _ in monitor.statuses() {} }
        #expect(await eventually { sources[0].starts == 1 })
        reader.cancel()
        #expect(await eventually { sources[0].cancels == 1 })
        let again = Task { @MainActor in for await _ in monitor.statuses() {} }
        #expect(await eventually { sources[1].starts == 1 })
        again.cancel()
        #expect(await eventually { sources[1].cancels == 1 })
    }

    @Test("The real NWPathMonitor source can be started and cancelled")
    func realSourceStartsAndCancels() {
        let source = NWPathSource()
        source.start(queue: DispatchQueue(label: "g2324-test"), onChange: { _ in })
        source.cancel()
    }
}
