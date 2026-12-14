import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("QiblahStats")
struct QiblahStatsTests {
    private typealias Samples = PreviewSamples
    private let locale = Locale(identifier: "en_CA")

    private func stats(place: String = Samples.qiblahPlace) -> QiblahStats {
        QiblahStats(
            bearingDegrees: Samples.qiblahBearing, direction: .northEast, distanceKm: Samples.qiblahDistanceKm,
            placeName: place, placeNote: Samples.qiblahPlaceNote
        )
    }

    @Test func torontoAtDefaultAndAX3() {
        assertSnapshot(of: stats().padding(20), name: "qiblahstats_toronto", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func longPlaceNameWrapsAtDefaultAndAX3() {
        assertSnapshot(
            of: stats(place: Samples.qiblahLongPlace).padding(20), name: "qiblahstats_long",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func atAX5() {
        assertSnapshot(
            of: stats(place: Samples.qiblahLongPlace).padding(20), name: "qiblahstats_ax5", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-11 the bearing has one decimal and the compass point; the distance is whole kilometres with a unit")
    func formatting() {
        #expect(stats().bearingText(locale: locale) == "54.6° NE")
        #expect(stats().distanceText(locale: locale) == "10,496 km")
    }

    @Test("G2-11 numbers follow the locale: French Canadian uses a comma and a space")
    func formattingFollowsTheLocale() {
        let french = Locale(identifier: "fr_CA")
        let distance = stats().distanceText(locale: french)
        #expect(stats().bearingText(locale: french).hasPrefix("54,6"))
        #expect(distance.contains("10") && distance.contains("496"))
        #expect(!distance.contains("10,496"))
    }

    @Test("G2-11 kilometres stay kilometres in a region that uses miles")
    func kilometresStay() {
        #expect(stats().distanceText(locale: Locale(identifier: "en_US")).hasSuffix("km"))
    }

    @Test("G2-11 the strip is three cells in a row, and stacks from one text step above the default")
    func stacking() {
        #expect(!QiblahStats.isStacked(for: .large))
        #expect(QiblahStats.isStacked(for: .xLarge))
        #expect(QiblahStats.isStacked(for: .accessibility5))
    }

    @Test("A11Y-3 each cell is one element that says what it is in words, with the direction spelled out")
    func labels() {
        let labels = stats().cellLabels(locale: locale)
        #expect(labels.count == 3)
        #expect(labels[0] == "Qiblah, 54.6 degrees, north-east, from north")
        #expect(labels[1] == "Makkah, 10,496 km away")
        #expect(labels[2] == "From Toronto, approximate")
    }

    @Test("G2-11 every compass point has an abbreviation and a spoken name, and matches the domain's raw values")
    func compassPoints() {
        #expect(QiblahStats.CompassPoint.allCases.map(\.abbreviation) == ["N", "NE", "E", "SE", "S", "SW", "W", "NW"])
        #expect(QiblahStats.CompassPoint.northEast.spokenName == "north-east")
        #expect(QiblahStats.CompassPoint.allCases.map(\.rawValue) == [
            "north", "northEast", "east", "southEast", "south", "southWest", "west", "northWest",
        ])
        #expect(QiblahStats.CompassPoint(rawValue: "northWest") == .northWest)
    }

    @Test("G2-11 the strip shows a place name only: nothing in it can hold coordinates")
    func neverShowsCoordinates() {
        // The place is a display name from the caller (the feature layer rounds or names it); the view has no
        // latitude or longitude input at all.
        let labels = stats().cellLabels(locale: locale).joined(separator: " ")
        #expect(!labels.contains("43.6"))
        #expect(!labels.contains("-79"))
    }
}
