import CoreLocation
import Foundation

/// One-shot positions from `CLLocationManager.requestLocation()`, rounded in the delegate callback itself.
/// A thin wrapper: the rounding and the authorization mapping are tested without Core Location.
@MainActor
public final class LiveLocationProvider: LocationProviding {
    private let manager: CLLocationManager
    private let delegate: LocationDelegate
    private var locationWaiters: [CheckedContinuation<Result<RoundedCoordinate, LocationError>, Never>] = []
    private var authorizationWaiters: [CheckedContinuation<LocationAuthorization, Never>] = []

    /// Creates the manager here, on the main actor, so Core Location calls back on the main thread
    /// (CLAUDE.md "Swift 6 strict concurrency"; Apple: callbacks use the run loop of the creating thread).
    public init() {
        manager = CLLocationManager()
        delegate = LocationDelegate()
        manager.delegate = delegate
        // Positions are kept to 2 dp (about 1 km), so a finer fix would only cost time and battery.
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        delegate.onFix = { [weak self] fix in self?.finishLocation(fix) }
        delegate.onAuthorization = { [weak self] status in self?.authorizationChanged(status) }
    }

    public var authorization: LocationAuthorization {
        LocationAuthorization(manager.authorizationStatus)
    }

    public func requestWhenInUseAuthorization() async -> LocationAuthorization {
        guard authorization == .notDetermined else { return authorization }
        return await withCheckedContinuation { continuation in
            authorizationWaiters.append(continuation)
            if authorizationWaiters.count == 1 {
                manager.requestWhenInUseAuthorization()
            }
        }
    }

    public func currentLocation() async throws(LocationError) -> RoundedCoordinate {
        guard authorization == .whenInUse else { throw .notAuthorized }
        let fix = await withCheckedContinuation { continuation in
            locationWaiters.append(continuation)
            if locationWaiters.count == 1 {
                manager.requestLocation()
            }
        }
        return try fix.get()
    }

    private func finishLocation(_ fix: Result<RoundedCoordinate, LocationError>) {
        let waiters = locationWaiters
        locationWaiters = []
        for waiter in waiters {
            waiter.resume(returning: fix)
        }
    }

    private func authorizationChanged(_ status: LocationAuthorization) {
        guard status != .notDetermined else { return }
        let waiters = authorizationWaiters
        authorizationWaiters = []
        for waiter in waiters {
            waiter.resume(returning: status)
        }
    }
}

/// Receives Core Location's callbacks on the main thread. A fix is rounded here, before it is passed anywhere:
/// the full-precision position goes no further than this type.
@MainActor
final class LocationDelegate: NSObject, CLLocationManagerDelegate {
    var onFix: ((Result<RoundedCoordinate, LocationError>) -> Void)?
    var onAuthorization: ((LocationAuthorization) -> Void)?

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        let fix = LocationFix.rounded(latitude: last.coordinate.latitude, longitude: last.coordinate.longitude)
        MainActor.assumeIsolated { onFix?(fix) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        MainActor.assumeIsolated { onFix?(.failure(.unavailable)) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = LocationAuthorization(manager.authorizationStatus)
        MainActor.assumeIsolated { onAuthorization?(status) }
    }
}
