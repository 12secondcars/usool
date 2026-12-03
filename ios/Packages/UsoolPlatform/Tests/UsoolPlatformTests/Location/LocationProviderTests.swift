import CoreLocation
import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G1-15 location service: When In Use only, rounded at the boundary")
@MainActor
struct LocationProviderTests {
    static let toronto = RoundedCoordinate(latitude: 43.6532, longitude: -79.3832)!

    @Test("A position comes out rounded to 2 dp: callers only ever see a RoundedCoordinate")
    func roundedOut() async throws {
        let provider = ScriptedLocationProvider(authorization: .whenInUse, results: [.success(Self.toronto)])
        let place = try await provider.currentLocation()
        #expect(place.areaKey == "43.65,-79.38")
        #expect(place.latitude == 43.65)
    }

    @Test("Without When In Use access it throws notAuthorized and does not ask", arguments: [
        LocationAuthorization.notDetermined, .denied, .restricted,
    ])
    func notAuthorized(_ authorization: LocationAuthorization) async {
        let provider = ScriptedLocationProvider(authorization: authorization, results: [.success(Self.toronto)])
        await #expect(throws: LocationError.notAuthorized) { try await provider.currentLocation() }
        #expect(provider.authorizationRequests == 0)
    }

    @Test("Asking for access asks for When In Use once and reports the answer")
    func asksWhenInUse() async {
        let provider = ScriptedLocationProvider(authorization: .notDetermined, answer: .whenInUse, results: [])
        #expect(await provider.requestWhenInUseAuthorization() == .whenInUse)
        #expect(provider.authorizationRequests == 1)
        #expect(provider.authorization == .whenInUse)
    }

    @Test("Asking again after an answer changes nothing")
    func answeredAlready() async {
        let provider = ScriptedLocationProvider(authorization: .denied, answer: .whenInUse, results: [])
        #expect(await provider.requestWhenInUseAuthorization() == .denied)
        #expect(provider.authorization == .denied)
    }

    @Test("Failures pass through; an empty script is unavailable")
    func failures() async {
        let provider = ScriptedLocationProvider(authorization: .whenInUse, results: [.failure(.unavailable)])
        await #expect(throws: LocationError.unavailable) { try await provider.currentLocation() }
        await #expect(throws: LocationError.unavailable) { try await provider.currentLocation() }
        #expect(provider.locationRequests == 2)
    }

    /// `.authorizedWhenInUse` is unavailable in the macOS SDK, where `swift test` runs, so that row is built from its
    /// raw value (4, `kCLAuthorizationStatusAuthorizedWhenInUse` in CLLocationManager.h).
    nonisolated static let authorizedWhenInUse = CLAuthorizationStatus(rawValue: 4)!

    @Test("Core Location's authorization maps to When In Use or nothing; Always is never more than When In Use",
          arguments: [
              (CLAuthorizationStatus.notDetermined, LocationAuthorization.notDetermined),
              (.restricted, .restricted),
              (.denied, .denied),
              (authorizedWhenInUse, .whenInUse),
              (.authorizedAlways, .whenInUse),
          ])
    func authorizationMapping(_ status: CLAuthorizationStatus, _ expected: LocationAuthorization) {
        #expect(LocationAuthorization(status) == expected)
    }

    @Test("A Core Location fix becomes a rounded coordinate, or invalidCoordinate when it is not a place")
    func fixRounding() {
        #expect(LocationFix.rounded(latitude: 43.6532, longitude: -79.3832) == .success(Self.toronto))
        #expect(LocationFix.rounded(latitude: .nan, longitude: 0) == .failure(.invalidCoordinate))
        #expect(LocationFix.rounded(latitude: 91, longitude: 0) == .failure(.invalidCoordinate))
    }
}
