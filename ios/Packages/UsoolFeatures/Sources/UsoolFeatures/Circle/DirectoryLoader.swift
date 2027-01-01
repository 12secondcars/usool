import Foundation
import UsoolAPI
import UsoolData
import UsoolDomain

/// A verified partner from `/directory` (PRD §6.16, 09 §7.8), as Circle reads it: where it is, when it was last
/// verified, and its Friday prayer and new-Muslim circle times when it gave them. The server stores those two as
/// free JSON; only the string fields Circle shows are read, and a missing one gives no row.
struct DirectoryPartner: Equatable, Sendable {
    let slug: String
    let name: String
    let coordinate: Qiblah.Coordinate?
    /// "yyyy-MM-dd".
    let verifiedOn: String
    /// "HH:mm", 24-hour.
    let jumuahTime: String?
    let circleDay: String?
    /// "HH:mm", 24-hour.
    let circleTime: String?
    /// Where to ask for a mentor (`contact_url`), shown only for the partner a partner link set.
    var contactURL: URL?
}

extension DirectoryPartner {
    init(_ org: Components.Schemas.PartnerOrg) {
        self.init(
            slug: org.slug, name: org.name, coordinate: Qiblah.Coordinate(latitude: org.lat, longitude: org.lon),
            verifiedOn: org.verifiedAt,
            jumuahTime: org.jumuah?.additionalProperties.value["time"] as? String,
            circleDay: org.newMuslimCircle?.additionalProperties.value["day"] as? String,
            circleTime: org.newMuslimCircle?.additionalProperties.value["time"] as? String,
            contactURL: org.contactUrl.flatMap(URL.init(string:))
        )
    }
}

protocol DirectoryLoading: Sendable {
    func partners() async throws -> [DirectoryPartner]
}

/// `/directory` behind its cache (`RemoteRoute.directory`): the cached answer while it is fresh, then the network,
/// then the last answer if the refresh fails. The request carries no location (SP-2): the phone filters.
struct APIDirectoryLoader: DirectoryLoading {
    private let cache: RemoteCacheRepository
    private let fetch: @Sendable () async throws -> Components.Schemas.DirectoryResponse

    init(client: UsoolAPIClient, cache: RemoteCacheRepository) {
        self.cache = cache
        fetch = { try await client.directory() }
    }

    func partners() async throws -> [DirectoryPartner] {
        let fetch = fetch
        let result = try await cache.data(for: .directory) { try JSONEncoder().encode(try await fetch()) }
        let response = try JSONDecoder().decode(Components.Schemas.DirectoryResponse.self, from: result.data)
        return response.partners.map(DirectoryPartner.init)
    }
}

/// No server in this build: there is never a directory.
struct UnavailableDirectory: DirectoryLoading {
    func partners() async throws -> [DirectoryPartner] { throw URLError(.notConnectedToInternet) }
}

/// The UI tests' directory (`-usool-directory`): fixed partners, answered at once.
struct ScriptedDirectory: DirectoryLoading {
    let partners: [DirectoryPartner]

    func partners() async throws -> [DirectoryPartner] { partners }
}

extension DirectoryPartner {
    /// `-usool-directory near`: two obvious test partners in downtown Toronto, never shown outside the UI tests.
    static let uiTestPartners = [
        DirectoryPartner(
            slug: "test-masjid", name: "TEST Masjid", coordinate: Qiblah.Coordinate(latitude: 43.65, longitude: -79.38),
            verifiedOn: "2999-01-01", jumuahTime: "13:30", circleDay: nil, circleTime: nil
        ),
        DirectoryPartner(
            slug: "test-circle", name: "TEST Circle", coordinate: Qiblah.Coordinate(latitude: 43.66, longitude: -79.39),
            verifiedOn: "2999-01-01", jumuahTime: nil, circleDay: "Sunday", circleTime: "10:00"
        ),
    ]
}
