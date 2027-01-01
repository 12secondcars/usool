import Testing
import UsoolPlatform
import UsoolUI
@testable import UsoolFeatures

// Settings' Location (docs/11 PlacePicker): suggestions as the user types, a chosen one resolved to a place. Only the
// typed text is searched; an empty field shows nothing.
@MainActor
@Suite("Place search")
struct PlaceSearchTests {
    private static let ottawa = PlaceResult(
        name: "Ottawa", latitude: 45.42, longitude: -75.70, timeZoneId: "America/Toronto"
    )
    private static let oslo = PlaceResult(name: "Oslo", latitude: 59.91, longitude: 10.75, timeZoneId: "Europe/Oslo")

    private final class Failing: PlaceSearching {
        func candidates(for query: String) async throws(PlaceSearchError) -> [PlaceCandidate] { throw .failed }
        func resolve(_ candidate: PlaceCandidate) async throws(PlaceSearchError) -> PlaceResult { throw .failed }
    }

    private func model(_ search: any PlaceSearching = ScriptedPlaceSearch(places: [ottawa, oslo])) -> PlaceSearchModel {
        PlaceSearchModel(search: search, wait: { _ in })
    }

    @Test("Typing offers the matching cities")
    func suggests() async {
        let model = model()
        await model.search("O")
        #expect(model.state == .results([
            PlaceSuggestion(id: "Ottawa", title: "Ottawa", subtitle: ""),
            PlaceSuggestion(id: "Oslo", title: "Oslo", subtitle: ""),
        ]))
        await model.search("Ott")
        #expect(model.state == .results([PlaceSuggestion(id: "Ottawa", title: "Ottawa", subtitle: "")]))
    }

    @Test("An empty field is idle; no match says so; a failure offers Try again")
    func states() async {
        let model = model()
        await model.search("  ")
        #expect(model.state == .idle)
        await model.search("Zz")
        #expect(model.state == .noResults)
        let failing = self.model(Failing())
        await failing.search("Ottawa")
        #expect(failing.state == .failed)
    }

    @Test("A chosen suggestion resolves to its place")
    func resolves() async {
        let model = model()
        await model.search("Ott")
        let place = await model.resolve(PlaceSuggestion(id: "Ottawa", title: "Ottawa", subtitle: ""))
        #expect(place == Self.ottawa)
    }
}
