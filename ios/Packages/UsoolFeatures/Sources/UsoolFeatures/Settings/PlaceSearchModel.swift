import Foundation
import Observation
import UsoolPlatform
import UsoolUI

/// The city search under Settings' Location (docs/11 `PlacePicker`): what the field shows while the user types, and
/// the chosen suggestion resolved to a place. A new keystroke cancels the search before it; `wait` is the pause
/// before searching (tests pass one that returns at once).
@MainActor
@Observable
final class PlaceSearchModel {
    var query = "" {
        didSet { if query != oldValue { schedule() } }
    }

    private(set) var state: PlacePicker.State = .idle
    private var candidates: [String: PlaceCandidate] = [:]
    private var pending: Task<Void, Never>?
    private let searcher: any PlaceSearching
    private let wait: @Sendable (Duration) async -> Void

    init(
        search: any PlaceSearching,
        wait: @escaping @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        searcher = search
        self.wait = wait
    }

    func retry() { schedule() }

    func search(_ text: String) async {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else {
            state = .idle
            return
        }
        state = .searching
        do {
            let found = try await searcher.candidates(for: text)
            guard !Task.isCancelled else { return }
            candidates = Dictionary(found.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            state = found.isEmpty ? .noResults : .results(found.map {
                PlaceSuggestion(id: $0.id, title: $0.title, subtitle: $0.subtitle)
            })
        } catch {
            guard !Task.isCancelled else { return }
            state = .failed
        }
    }

    /// The place for a suggestion this search offered; nil if it cannot be found now.
    func resolve(_ suggestion: PlaceSuggestion) async -> PlaceResult? {
        guard let candidate = candidates[suggestion.id] else { return nil }
        do {
            return try await searcher.resolve(candidate)
        } catch {
            state = .failed
            return nil
        }
    }

    private func schedule() {
        pending?.cancel()
        let text = query
        pending = Task { [wait] in
            await wait(.milliseconds(300))
            guard !Task.isCancelled else { return }
            await search(text)
        }
    }
}
