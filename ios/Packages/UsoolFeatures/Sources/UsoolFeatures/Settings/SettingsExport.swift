import Foundation
import SwiftData
import UsoolData
import UsoolPlatform

/// What Settings needs from outside the screen: the export's file and the city search.
enum SettingsExport {
    /// PRD §6.17: the export as a JSON file in the temporary folder, for the share sheet; nil if it could not be
    /// written.
    static func write(_ container: ModelContainer) async -> URL? {
        guard let data = try? await DataExporter(container: container).export() else { return nil }
        let url = FileManager.default.temporaryDirectory.appending(path: "Usool export.json")
        do {
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return url
        } catch {
            return nil
        }
    }

    /// Settings' city search: MapKit's, or a fixed one for the UI tests (`-usool-places`).
    @MainActor
    static func places(for options: LaunchOptions) -> any PlaceSearching {
        guard options.scriptedPlaces else { return LivePlaceSearch() }
        return ScriptedPlaceSearch(places: [
            PlaceResult(name: "Ottawa", latitude: 45.42, longitude: -75.70, timeZoneId: "America/Toronto"),
            PlaceResult(name: "Oslo", latitude: 59.91, longitude: 10.75, timeZoneId: "Europe/Oslo"),
        ])
    }

    /// The phone's position, or for the UI tests (`-usool-location toronto`) downtown Toronto once the user says yes
    /// to the permission (E2E-1).
    @MainActor
    static func location(for options: LaunchOptions) -> any LocationProviding {
        guard options.scriptedLocation, let toronto = RoundedCoordinate(latitude: 43.65, longitude: -79.38) else {
            return LiveLocationProvider()
        }
        return ScriptedLocationProvider(
            authorization: .notDetermined, answer: .whenInUse, results: Array(repeating: .success(toronto), count: 50)
        )
    }
}
