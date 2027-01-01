import Foundation
import MapKit

/// City search with MapKit (docs/11 `PlacePicker`): `MKLocalSearchCompleter` for suggestions as the user types, then
/// `MKLocalSearch` for the chosen one's position and time zone. Only the typed text goes to Apple; the phone's
/// position is never given to the search.
@MainActor
public final class LivePlaceSearch: NSObject, PlaceSearching {
    private let completer = MKLocalSearchCompleter()
    /// The caller waiting for the completer: true when it has new results, false when it failed, nil when a newer
    /// query replaced this one. Only the flag crosses; the results are read here, on the main actor.
    private var waiting: CheckedContinuation<Bool?, Never>?
    private var completions: [String: MKLocalSearchCompletion] = [:]

    override public init() {
        super.init()
        completer.resultTypes = .address
        completer.delegate = self
    }

    public func candidates(for query: String) async throws(PlaceSearchError) -> [PlaceCandidate] {
        // A newer query replaces an older one: the older caller gets no suggestions.
        finish(nil)
        // The same text again: the completer would not call back, so its last answer stands.
        if query != completer.queryFragment || completer.isSearching {
            let outcome = await withCheckedContinuation { continuation in
                waiting = continuation
                completer.queryFragment = query
            }
            guard let succeeded = outcome else { return [] }
            guard succeeded else { throw .failed }
        }
        let results = completer.results
        completions = [:]
        return results.map { completion in
            let id = "\(completion.title)\u{1F}\(completion.subtitle)"
            completions[id] = completion
            return PlaceCandidate(id: id, title: completion.title, subtitle: completion.subtitle)
        }
    }

    public func resolve(_ candidate: PlaceCandidate) async throws(PlaceSearchError) -> PlaceResult {
        guard let completion = completions[candidate.id] else { throw .failed }
        let item: MKMapItem
        do {
            guard let first = try await MKLocalSearch(request: MKLocalSearch.Request(completion: completion))
                .start().mapItems.first else { throw PlaceSearchError.failed }
            item = first
        } catch {
            throw .failed
        }
        let coordinate = item.location.coordinate
        return PlaceResult(
            name: candidate.title, latitude: coordinate.latitude, longitude: coordinate.longitude,
            timeZoneId: item.timeZone?.identifier
        )
    }

    private func finish(_ outcome: Bool?) {
        waiting?.resume(returning: outcome)
        waiting = nil
    }
}

// The completer calls its delegate on the main thread, where it was made (it runs on the main run loop).
extension LivePlaceSearch: MKLocalSearchCompleterDelegate {
    public nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        MainActor.assumeIsolated { finish(true) }
    }

    public nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        MainActor.assumeIsolated {
            finish(false)
            // Cleared, so Try again with the same text searches again instead of repeating the failed answer.
            self.completer.queryFragment = ""
        }
    }
}
