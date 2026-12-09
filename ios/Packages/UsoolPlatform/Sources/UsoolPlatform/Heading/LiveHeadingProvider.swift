#if os(iOS)
import CoreLocation
import Foundation

/// The compass from `CLLocationManager` heading updates (ARCHITECTURE §5.3), iOS only (heading updates are
/// unavailable on macOS). A thin wrapper: every decision is in `HeadingPipeline` and `InterfaceOrientation`,
/// which are tested without Core Location.
@MainActor
public final class LiveHeadingProvider: HeadingProviding {
    private let manager: CLLocationManager
    private let delegate: HeadingDelegate
    private var pipeline = HeadingPipeline()
    private var continuation: AsyncStream<HeadingReading>.Continuation?
    private var streamNumber = 0

    /// Creates the manager here, on the main actor, so Core Location calls back on the main thread
    /// (CLAUDE.md "Swift 6 strict concurrency"; Apple: callbacks use the run loop of the creating thread).
    public init() {
        manager = CLLocationManager()
        delegate = HeadingDelegate()
        manager.delegate = delegate
        // True north needs location running; a coarse fix is enough and nothing reads it (see the delegate).
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        delegate.onSample = { [weak self] sample in self?.receive(sample) }
    }

    public var isHeadingAvailable: Bool {
        CLLocationManager.headingAvailable()
    }

    public func readings() -> AsyncStream<HeadingReading> {
        continuation?.finish()
        streamNumber += 1
        let number = streamNumber
        pipeline = HeadingPipeline()
        let (stream, continuation) = AsyncStream.makeStream(
            of: HeadingReading.self, bufferingPolicy: .bufferingNewest(1)
        )
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.stop(number) }
        }
        self.continuation = continuation
        guard isHeadingAvailable else {
            continuation.finish()
            return stream
        }
        // trueHeading is only valid while location updates run (CLHeading docs). Only start them with When In Use
        // access already granted: this never asks for permission, and never runs in the background.
        if LocationAuthorization(manager.authorizationStatus) == .whenInUse {
            manager.startUpdatingLocation()
        }
        manager.startUpdatingHeading()
        return stream
    }

    public func setInterfaceOrientation(_ orientation: InterfaceOrientation) {
        // Deprecated from iOS 27 in favour of headingBody; the deployment target is iOS 26 (ADR 017).
        guard let reference = orientation.headingOrientation else { return }
        manager.headingOrientation = reference
    }

    private func receive(_ sample: HeadingSample) {
        guard let continuation, let reading = pipeline.receive(sample) else { return }
        continuation.yield(reading)
    }

    /// Stops the sensors when the stream that started them ends, unless a newer stream has taken over.
    private func stop(_ number: Int) {
        guard number == streamNumber else { return }
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
        continuation = nil
    }
}

/// Receives Core Location's callbacks on the main thread and passes on only heading numbers.
@MainActor
final class HeadingDelegate: NSObject, CLLocationManagerDelegate {
    var onSample: ((HeadingSample) -> Void)?

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let sample = HeadingSample(
            trueHeading: newHeading.trueHeading,
            magneticHeading: newHeading.magneticHeading,
            headingAccuracy: newHeading.headingAccuracy
        )
        MainActor.assumeIsolated { onSample?(sample) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Location runs only so Core Location can work out true north. Positions are dropped here, unread.
    }
}
#endif
