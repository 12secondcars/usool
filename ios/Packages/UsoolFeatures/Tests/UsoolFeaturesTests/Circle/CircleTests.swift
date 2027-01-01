import Foundation
import Testing
import UsoolAPI
import UsoolData
import UsoolDomain
@testable import UsoolFeatures

// G3-17, Circle (PRD 6.16, frame 11): Near you lists verified partners within 50 km of the user's place, nearest
// first, picked on the phone from `/directory`, which takes no location. Nothing is listed that the directory did
// not give, so no placeholder can show.

@MainActor
@Suite("Circle")
struct CircleTests {
    /// 29 Nov 2026, 12:00 in Toronto.
    nonisolated private static let now = Date(timeIntervalSince1970: 1_795_971_600)
    nonisolated private static let toronto = Qiblah.Coordinate(latitude: 43.65, longitude: -79.38)!

    nonisolated private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Toronto")!
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    nonisolated private static func partner(
        _ slug: String, latitude: Double = 43.65, longitude: Double = -79.38, verified: String = "2026-11-01",
        jumuah: String? = nil, circle: (day: String, time: String)? = nil, contact: String? = nil
    ) -> DirectoryPartner {
        DirectoryPartner(
            slug: slug, name: "TEST \(slug)", coordinate: Qiblah.Coordinate(latitude: latitude, longitude: longitude),
            verifiedOn: verified, jumuahTime: jumuah, circleDay: circle?.day, circleTime: circle?.time,
            contactURL: contact.flatMap(URL.init(string:))
        )
    }

    private func model(
        _ partners: [DirectoryPartner], origin: Qiblah.Coordinate? = toronto, partnerSlug: String? = nil
    ) -> CircleModel {
        CircleModel(
            origin: origin, partnerSlug: partnerSlug, loader: ScriptedDirectory(partners: partners),
            now: { Self.now }, calendar: Self.calendar
        )
    }

    @Test("A partner link's partner offers its mentor contact, even with no place; a lapsed one does not")
    func mentor() async throws {
        let noor = Self.partner("noor", latitude: 45.5, longitude: -73.6, contact: "https://example.org/mentor")
        let withLink = model([noor], origin: nil, partnerSlug: "noor")
        await withLink.load()
        #expect(withLink.mentor == CircleModel.Mentor(name: "TEST noor", contact: try #require(noor.contactURL)))
        #expect(withLink.nearYou == .noLocation)
        let old = Self.partner("old", verified: "2024-01-01", contact: "https://example.org")
        let lapsed = model([old], partnerSlug: "old")
        await lapsed.load()
        #expect(lapsed.mentor == nil)
        let noContact = model([Self.partner("quiet")], partnerSlug: "quiet")
        await noContact.load()
        #expect(noContact.mentor == nil, "No way to ask, so Find a mentor stays")
        let insecure = model([Self.partner("http", contact: "http://example.org")], partnerSlug: "http")
        await insecure.load()
        #expect(insecure.mentor == nil)
    }

    @Test("Without a place, Near you asks for a city and never loads the directory")
    func noLocation() async {
        let loader = CountingDirectory()
        let model = CircleModel(
            origin: nil, partnerSlug: nil, loader: loader, now: { Self.now }, calendar: Self.calendar
        )
        await model.load()
        #expect(model.nearYou == .noLocation)
        #expect(await loader.calls == 0)
    }

    @Test("Lists the verified partners within 50 km, nearest first, as their Friday prayer and circle rows")
    func rows() async {
        let model = model([
            Self.partner("far", latitude: 45.42, longitude: -75.70, jumuah: "13:00"),
            Self.partner("mississauga", latitude: 43.59, longitude: -79.64, circle: ("Sunday", "10:00")),
            Self.partner("stale", verified: "2025-11-28", jumuah: "13:15"),
            Self.partner("downtown", jumuah: "13:30", circle: ("Saturday", "18:00")),
        ])
        await model.load()
        // The formatter writes a narrow no-break space before "PM"; the words are what matter here.
        guard case let .rows(rows) = model.nearYou else {
            Issue.record("expected rows, got \(model.nearYou)")
            return
        }
        let spaced = rows.map {
            CircleModel.Row(id: $0.id, kind: $0.kind, name: $0.name, time: $0.time.replacing("\u{202F}", with: " "))
        }
        #expect(spaced == ([
            .init(id: "downtown.jumuah", kind: .fridayPrayer, name: "TEST downtown", time: "1:30 PM"),
            .init(id: "downtown.circle", kind: .newMuslimCircle, name: "TEST downtown", time: "Saturday 6:00 PM"),
            .init(id: "mississauga.circle", kind: .newMuslimCircle, name: "TEST mississauga", time: "Sunday 10:00 AM"),
        ] as [CircleModel.Row]))
    }

    @Test("A partner with no Friday prayer or circle time gives no row, so nothing blank is shown")
    func noTimesNoRow() async {
        let model = model([Self.partner("quiet"), Self.partner("odd", jumuah: "later")])
        await model.load()
        #expect(model.nearYou == .noPartners)
    }

    @Test("No partners nearby, or no answer and nothing cached, shows the no-partners state")
    func noPartners() async {
        let empty = model([])
        await empty.load()
        #expect(empty.nearYou == .noPartners)
        let offline = CircleModel(
            origin: Self.toronto, partnerSlug: nil, loader: UnavailableDirectory(), now: { Self.now },
            calendar: Self.calendar
        )
        await offline.load()
        #expect(offline.nearYou == .noPartners)
    }

    @Test("A directory partner is read from the API's PartnerOrg, times and all")
    func fromTheWire() throws {
        let json = """
        {"id":"p1","slug":"test-masjid","name":"TEST Masjid","type":"masjid","city":"TEST-CITY","lat":43.65,\
        "lon":-79.38,"schools":[],"verifiedAt":"2026-11-01","jumuah":{"time":"13:30","language":"English"},\
        "newMuslimCircle":{"day":"Sunday","time":"10:00","frequency":"weekly"},"contactUrl":"https://example.org/c"}
        """
        let org = try JSONDecoder().decode(Components.Schemas.PartnerOrg.self, from: Data(json.utf8))
        #expect(DirectoryPartner(org) == DirectoryPartner(
            slug: "test-masjid", name: "TEST Masjid", coordinate: Self.toronto, verifiedOn: "2026-11-01",
            jumuahTime: "13:30", circleDay: "Sunday", circleTime: "10:00",
            contactURL: URL(string: "https://example.org/c")
        ))
    }
}

private actor CountingDirectory: DirectoryLoading {
    var calls = 0
    func partners() async throws -> [DirectoryPartner] {
        calls += 1
        return []
    }
}
