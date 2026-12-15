import Foundation

public enum NetworkStatus: Hashable, Sendable {
    case online
    case offline

    /// `NWPath.Status.satisfied` is online. `unsatisfied` and `requiresConnection` ("not available, but
    /// establishing a new connection may activate the path") are both offline: the banner says so and retry waits
    /// for the next change.
    init(pathSatisfied: Bool) {
        self = pathSatisfied ? .online : .offline
    }
}

/// Whether the phone has a usable network path (`NWPathMonitor`), for `OfflineBanner` and retry on reconnect
/// (ADR 026 §6). It reads the path's status only: no interface names, addresses or hosts.
///
/// **Features never gate a request on it.** Usool is offline first: try, then fall back to what is on the device.
/// The status can be stale or wrong (a captive portal, a path that has just changed), so it drives only the
/// banner and the retry on reconnect.
@MainActor
public protocol NetworkMonitor: AnyObject {
    /// `.online` until the first path arrives, so the offline banner never flashes at launch.
    var status: NetworkStatus { get }
    /// The current status, then every change. Ends when the reading task is cancelled.
    func statuses() -> AsyncStream<NetworkStatus>
}

/// A monitor the test or preview drives by hand: `setStatus` is the only way the status changes.
@MainActor
public final class ScriptedNetworkMonitor: NetworkMonitor {
    public private(set) var status: NetworkStatus
    private var continuations: [UUID: AsyncStream<NetworkStatus>.Continuation] = [:]

    public init(status: NetworkStatus = .online) {
        self.status = status
    }

    /// Changes the status and tells every reader. Setting the status it already has tells no one.
    public func setStatus(_ newStatus: NetworkStatus) {
        guard newStatus != status else { return }
        status = newStatus
        for continuation in continuations.values {
            continuation.yield(newStatus)
        }
    }

    public func statuses() -> AsyncStream<NetworkStatus> {
        let id = UUID()
        let (stream, continuation) = AsyncStream.makeStream(of: NetworkStatus.self)
        continuation.yield(status)
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.continuations[id] = nil }
        }
        return stream
    }
}
