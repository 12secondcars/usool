import Foundation
import Testing
@testable import UsoolAPI

/// A defect found by the second G1 privacy gate (code-reviewer, 3 Dec 2026). Red until the owner fixes it.
///
/// `AreaKey` rounds `-0.004` to `-0.0`, and the runtime writes a `Double` with `description`, so the request says
/// `lat=-0.0`. A value in (-0.005, 0) then goes out as `-0.0` and one in [0, 0.005) as `0.0`: the sign splits the
/// 2 dp cell in two, finer than the promised area. It matters on the equator and the Greenwich meridian.
/// `PrayerArea` and `RoundedCoordinate` already guard against this; `AreaKey` does not.
@Suite("PrivacyGate2 AreaKey")
struct PrivacyGate2AreaKeyTests {
    @Test("SP-2 a coordinate just below zero goes out as 0.0, never -0.0, on prayer-times and fasting")
    func noNegativeZeroOnTheWire() async throws {
        let stub = StubURLProtocol.make(status: 422, json: #"{"detail":"stub"}"#)
        let api = UsoolAPIClient(baseURL: stub.baseURL, session: stub.session)
        let area = try AreaKey(latitude: -0.004, longitude: -0.001)

        #expect(area.latitude.sign == .plus && area.longitude.sign == .plus)
        _ = try? await api.prayerTimes(area: area, from: "2026-11-29")
        _ = try? await api.fasting(area: area, date: "2026-11-29")

        let requests = StubURLProtocol.requests(for: stub.host)
        #expect(requests.count == 2)
        for request in requests {
            let url = try #require(request.url)
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let sent = Dictionary(items.map { ($0.name, $0.value ?? "") }) { first, _ in first }
            #expect(sent["lat"] == "0.0", "\(url.path()) sent lat=\(sent["lat"] ?? "nil")")
            #expect(sent["lon"] == "0.0", "\(url.path()) sent lon=\(sent["lon"] ?? "nil")")
        }
    }

    @Test("SP-2 values around zero collapse to one cell on both coordinates and both signs")
    func aroundZeroTable() throws {
        let nearZero: [Double] = [-0.0049, -0.004, -0.001, -0.0, 0.0, 0.001, 0.004, 0.0049]
        for value in nearZero {
            let area = try AreaKey(latitude: value, longitude: value)
            #expect(area.latitude == 0 && area.latitude.sign == .plus, "lat \(value)")
            #expect(area.longitude == 0 && area.longitude.sign == .plus, "lon \(value)")
        }
        #expect(try AreaKey(latitude: -0.005, longitude: 0.005).latitude == -0.01)
        #expect(try AreaKey(latitude: -0.005, longitude: 0.005).longitude == 0.01)
        #expect(try AreaKey(latitude: 0.0, longitude: -0.0049) == AreaKey(latitude: -0.0049, longitude: 0.0))
    }

    @Test("SP-2 a coordinate that is not finite or out of range cannot be an AreaKey")
    func invalidCoordinatesAreRefused() {
        let bad: [(Double, Double)] = [
            (.nan, 0), (0, .nan), (.infinity, 0), (0, -.infinity),
            (90.01, 0), (-90.01, 0), (0, 180.01), (0, -180.01), (91, 200),
        ]
        for (lat, lon) in bad {
            #expect(throws: AreaKeyError.invalidCoordinate, "\(lat), \(lon)") {
                try AreaKey(latitude: lat, longitude: lon)
            }
        }
    }

    @Test("SP-2 the limits themselves are valid and unchanged")
    func limitsAreValid() throws {
        let corner = try AreaKey(latitude: 90, longitude: -180)
        #expect(corner.latitude == 90 && corner.longitude == -180)
        #expect(try AreaKey(latitude: -90, longitude: 180).latitude == -90)
        // Rounds to the limit, so it is still inside it: a value that rounds past it is not.
        #expect(try AreaKey(latitude: 90.0, longitude: 179.999).longitude == 180)
    }
}
