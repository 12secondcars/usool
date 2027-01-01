import Foundation

/// A city the user picked: its name, where it is and its time zone. Stays on the device; anything sent to a server
/// is rounded first (`RoundedCoordinate`).
public struct PlaceResult: Equatable, Sendable {
    public let name: String
    public let latitude: Double
    public let longitude: Double
    public let timeZoneId: String?

    public init(name: String, latitude: Double, longitude: Double, timeZoneId: String?) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneId = timeZoneId
    }
}

/// One line of the city search: what to show, and the handle to resolve it with.
public struct PlaceCandidate: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String

    public init(id: String, title: String, subtitle: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
    }
}

public enum PlaceSearchError: Error, Equatable, Sendable {
    /// The search service did not answer.
    case failed
}

/// City search for Settings' Location (docs/11 `PlacePicker`): suggestions as the user types, then the chosen one
/// resolved to a place. Only the typed text leaves the phone, to Apple's search; never the phone's position.
@MainActor
public protocol PlaceSearching: AnyObject {
    func candidates(for query: String) async throws(PlaceSearchError) -> [PlaceCandidate]
    func resolve(_ candidate: PlaceCandidate) async throws(PlaceSearchError) -> PlaceResult
}

/// Answers from a fixed list: for tests, previews and the UI tests (`-usool-places`).
@MainActor
public final class ScriptedPlaceSearch: PlaceSearching {
    private let places: [PlaceResult]

    public init(places: [PlaceResult]) {
        self.places = places
    }

    public func candidates(for query: String) async throws(PlaceSearchError) -> [PlaceCandidate] {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !needle.isEmpty else { return [] }
        return places.filter { $0.name.lowercased().hasPrefix(needle) }
            .map { PlaceCandidate(id: $0.name, title: $0.name, subtitle: "") }
    }

    public func resolve(_ candidate: PlaceCandidate) async throws(PlaceSearchError) -> PlaceResult {
        guard let place = places.first(where: { $0.name == candidate.id }) else { throw .failed }
        return place
    }
}
