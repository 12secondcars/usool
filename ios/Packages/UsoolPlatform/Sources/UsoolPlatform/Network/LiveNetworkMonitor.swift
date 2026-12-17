import Foundation
import Network

/// The path updates behind `LiveNetworkMonitor`, so a test can count starts and cancels without the network.
protocol PathSource: Sendable {
    /// Begins reporting; `onChange` is called on `queue`, one or more times.
    func start(queue: DispatchQueue, onChange: @escaping @Sendable (NetworkStatus) -> Void)
    /// Stops reporting for good. A new source is made for the next start.
    func cancel()
}

/// `NWPathMonitor`, used as Apple documents it. From `Network/path_monitor.h`: `nw_path_monitor_start` "Starts the
/// path monitor"; the queue is where "all blocks will be scheduled" and must be set before starting; the update
/// handler is "called one or more times after calling nw_path_monitor_start"; `nw_path_monitor_cancel` "Cancel the
/// path monitor". A cancelled monitor is not reused: `LiveNetworkMonitor` asks for a fresh source each time.
struct NWPathSource: PathSource {
    private let monitor = NWPathMonitor()

    func start(queue: DispatchQueue, onChange: @escaping @Sendable (NetworkStatus) -> Void) {
        monitor.pathUpdateHandler = { path in
            onChange(NetworkStatus(pathSatisfied: path.status == .satisfied))
        }
        monitor.start(queue: queue)
    }

    func cancel() {
        monitor.cancel()
    }
}

/// The network status from `NWPathMonitor` (ADR 026 §6). It watches only while at least one reader is reading
/// `statuses()`: the first reader starts a source and the last one to end cancels it, so nothing runs in the
/// background for nobody.
@MainActor
public final class LiveNetworkMonitor: NetworkMonitor {
    public private(set) var status: NetworkStatus = .online

    private let makeSource: @Sendable () -> any PathSource
    private var source: (any PathSource)?
    private var pump: Task<Void, Never>?
    private var continuations: [UUID: AsyncStream<NetworkStatus>.Continuation] = [:]

    public convenience init() {
        self.init(makeSource: { NWPathSource() })
    }

    init(makeSource: @escaping @Sendable () -> any PathSource) {
        self.makeSource = makeSource
    }

    public func statuses() -> AsyncStream<NetworkStatus> {
        let id = UUID()
        let (stream, continuation) = AsyncStream.makeStream(of: NetworkStatus.self)
        continuation.yield(status)
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.readerEnded(id) }
        }
        startIfNeeded()
        return stream
    }

    private func startIfNeeded() {
        guard source == nil else { return }
        let source = makeSource()
        self.source = source
        let (updates, updateContinuation) = AsyncStream.makeStream(of: NetworkStatus.self)
        // Updates arrive on the monitor's own queue and are read back here in order, on the main actor.
        pump = Task { @MainActor [weak self] in
            for await update in updates {
                self?.apply(update)
            }
        }
        source.start(queue: DispatchQueue(label: "org.usool.network-monitor")) { update in
            updateContinuation.yield(update)
        }
    }

    private func apply(_ update: NetworkStatus) {
        guard update != status else { return }
        status = update
        for continuation in continuations.values {
            continuation.yield(update)
        }
    }

    private func readerEnded(_ id: UUID) {
        continuations[id] = nil
        guard continuations.isEmpty, let source else { return }
        source.cancel()
        self.source = nil
        // Nobody is watching, so the last path is no longer known; the next reader starts from `.online` again.
        status = .online
        pump?.cancel()
        pump = nil
    }
}
