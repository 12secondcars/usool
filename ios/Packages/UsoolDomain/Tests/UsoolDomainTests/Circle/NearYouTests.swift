import Foundation
import Testing
@testable import UsoolDomain

@Suite("G3-17 Near you: partners within 50 km, nearest first, verified in the last 12 months")
struct NearYouTests {
    private struct Place: Equatable {
        let name: String
        let latitude: Double
        let longitude: Double
    }

    private static let toronto = Qiblah.Coordinate(latitude: 43.65, longitude: -79.38)!
    private static let places = [
        Place(name: "ottawa", latitude: 45.42, longitude: -75.70), // about 350 km
        Place(name: "mississauga", latitude: 43.59, longitude: -79.64), // about 22 km
        Place(name: "hamilton", latitude: 43.26, longitude: -79.87), // about 58 km
        Place(name: "downtown", latitude: 43.65, longitude: -79.38), // 0 km
        Place(name: "nowhere", latitude: 91, longitude: 0), // no coordinate
    ]

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Toronto")!
        return calendar
    }

    /// 29 Nov 2026, 12:00 in Toronto.
    private static let today = Date(timeIntervalSince1970: 1_795_971_600)

    @Test("Keeps what is within 50 km, nearest first")
    func within() {
        let near = NearYou.within(Self.places, of: Self.toronto) {
            Qiblah.Coordinate(latitude: $0.latitude, longitude: $0.longitude)
        }
        #expect(near.map(\.name) == ["downtown", "mississauga"])
    }

    @Test("The distance between two points matches the haversine reference")
    func distance() throws {
        let mississauga = try #require(Qiblah.Coordinate(latitude: 43.59, longitude: -79.64))
        #expect(abs(Qiblah.distanceKm(from: Self.toronto, to: mississauga) - 21.9) < 0.2)
        #expect(Qiblah.distanceKm(from: Self.toronto, to: Self.toronto) == 0)
        #expect(Qiblah.distanceKm(from: Self.toronto) == Qiblah.distanceKm(from: Self.toronto, to: Qiblah.kaabah))
    }

    @Test("A partner is current when verified on or after the same day a year ago, as the server decides")
    func verified() {
        #expect(NearYou.isCurrent(verifiedOn: "2026-11-01", today: Self.today, calendar: Self.calendar))
        #expect(NearYou.isCurrent(verifiedOn: "2025-11-29", today: Self.today, calendar: Self.calendar))
        #expect(!NearYou.isCurrent(verifiedOn: "2025-11-28", today: Self.today, calendar: Self.calendar))
        #expect(!NearYou.isCurrent(verifiedOn: "not a date", today: Self.today, calendar: Self.calendar))
    }
}
