import Foundation
import Observation

/// One city the search offers. The id is opaque: only the search provider can turn it back into a place, and the
/// screen asks it to. A suggestion holds words to show and nothing else, so no coordinate can reach a view.
public struct PlaceSuggestion: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String

    public init(id: String, title: String, subtitle: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
    }
}

/// Where city suggestions come from. UsoolUI defines only this seam. The live implementation (Apple's
/// `MKLocalSearchCompleter`) is built in `UsoolPlatform` (G3) after its own privacy review, because the typed text
/// goes to Apple; UsoolUI imports no MapKit. Tests and previews use a mock.
public protocol PlaceSuggesting: Sendable {
    /// Suggestions for the text typed so far, already trimmed and never empty. May throw (offline, service error).
    func suggestions(for query: String) async throws -> [PlaceSuggestion]
}

/// Turns what is typed into the state `PlacePicker` shows. The screen calls `update(query:)` when the text changes
/// (for example from `.task(id: query)`, which cancels the earlier call). An answer to an older query never
/// replaces the state of a newer one. It holds the state for the view and nothing else: no history, no storage.
@MainActor
@Observable
public final class PlaceSearch {
    public private(set) var state: PlacePicker.State = .idle

    @ObservationIgnored private let suggester: any PlaceSuggesting
    @ObservationIgnored private var generation = 0

    public init(suggester: any PlaceSuggesting) {
        self.suggester = suggester
    }

    public func update(query: String) async {
        generation += 1
        let mine = generation
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            state = .idle
            return
        }
        state = .searching
        do {
            let items = try await suggester.suggestions(for: trimmed)
            guard mine == generation else { return }
            state = items.isEmpty ? .noResults : .results(items)
        } catch is CancellationError {
            return
        } catch {
            guard mine == generation else { return }
            state = .failed
        }
    }
}
