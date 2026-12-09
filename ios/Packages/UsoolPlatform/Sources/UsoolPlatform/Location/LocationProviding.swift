import CoreLocation
import Foundation

/// Location access, as Usool sees it. There is no "always": Usool only ever asks for When In Use (CLAUDE.md
/// rule 2), and if Always were somehow granted it is used exactly like When In Use.
public enum LocationAuthorization: Hashable, Sendable {
    case notDetermined, restricted, denied, whenInUse

    public init(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .notDetermined
        case .restricted: self = .restricted
        case .denied: self = .denied
        case .authorizedWhenInUse, .authorizedAlways: self = .whenInUse
        @unknown default: self = .denied
        }
    }
}

public enum LocationError: Error, Hashable, Sendable {
    /// No When In Use access. The service never asks on its own; only the permission flow does (G2-18).
    case notAuthorized
    /// Core Location could not get a fix.
    case unavailable
    /// The fix was not a position on the Earth.
    case invalidCoordinate
}

/// Where a Core Location fix becomes a `RoundedCoordinate`: the boundary past which no full-precision position
/// travels (G1-15).
enum LocationFix {
    static func rounded(latitude: Double, longitude: Double) -> Result<RoundedCoordinate, LocationError> {
        guard let rounded = RoundedCoordinate(latitude: latitude, longitude: longitude) else {
            return .failure(.invalidCoordinate)
        }
        return .success(rounded)
    }
}

/// The phone's position for prayer times and the qiblah (ARCHITECTURE §5.1, §5.3), rounded to 2 dp before anything
/// outside this module sees it. In the foreground only: no background location of any kind.
@MainActor
public protocol LocationProviding: AnyObject {
    var authorization: LocationAuthorization { get }

    /// Asks for When In Use access, the only access Usool asks for, and returns the answer. Asks only while the
    /// user has not answered yet. Only the location permission flow calls this (G2-18).
    func requestWhenInUseAuthorization() async -> LocationAuthorization

    /// One position, rounded to 2 dp. Throws `notAuthorized` without When In Use access (it never asks).
    func currentLocation() async throws(LocationError) -> RoundedCoordinate
}

/// Answers from a fixed script: for tests and previews.
@MainActor
public final class ScriptedLocationProvider: LocationProviding {
    public private(set) var authorization: LocationAuthorization
    public private(set) var authorizationRequests = 0
    public private(set) var locationRequests = 0
    private let answer: LocationAuthorization
    private var results: [Result<RoundedCoordinate, LocationError>]

    /// `answer` is what the user says if asked while `authorization` is `notDetermined`.
    public init(
        authorization: LocationAuthorization,
        answer: LocationAuthorization = .whenInUse,
        results: [Result<RoundedCoordinate, LocationError>]
    ) {
        self.authorization = authorization
        self.answer = answer
        self.results = results
    }

    public func requestWhenInUseAuthorization() async -> LocationAuthorization {
        authorizationRequests += 1
        if authorization == .notDetermined {
            authorization = answer
        }
        return authorization
    }

    public func currentLocation() async throws(LocationError) -> RoundedCoordinate {
        locationRequests += 1
        guard authorization == .whenInUse else { throw .notAuthorized }
        guard !results.isEmpty else { throw .unavailable }
        return try results.removeFirst().get()
    }
}
