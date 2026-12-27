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
            of: stats(place: Samples.qiblahLongWord).padding(20), name: "qiblahstats_long",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    /// docs/13 §4.3 QB-10: Jakarta, 295.2 degrees (north-west), 7,920 km. Its own numbers, not another place's.
    @Test func threeDigitBearingOnThe375Phone() {
        let wide = QiblahStats(
            bearingDegrees: Samples.qiblahBearingJakarta, direction: .northWest,
            distanceKm: Samples.qiblahDistanceKmJakarta, placeName: Samples.qiblahPlaceJakarta,
            placeNote: Samples.qiblahPlaceNote
        )
        assertSnapshot(of: wide.padding(20), name: "qiblahstats_wide", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test("G2-30 a place name of several short words wraps inside its cell; the strip stays three in a row")
    func longPlaceWrapsInItsCell() {
        let toronto = LayoutMeasure.size(of: stats(), width: 335)
        // Test input for the layout rule, not a place: five short words, each far narrower than a cell.
        let long = LayoutMeasure.size(of: stats(place: "One Two Three Four Five"), width: 335)
        #expect(long.height < toronto.height * 2, "\(long.height) vs \(toronto.height)")
    }

    @Test("G2-30 a word that cannot break and does not fit its cell stacks the strip")
    func unbreakableWordStacks() {
        let toronto = LayoutMeasure.size(of: stats(), width: 335)
        let word = LayoutMeasure.size(of: stats(place: String(repeating: "W", count: 16)), width: 335)
        #expect(word.height > toronto.height * 2, "\(word.height) vs \(toronto.height)")
    }

    @Test func atAX5() {
        assertSnapshot(
            of: stats(place: Samples.qiblahLongWord).padding(20), name: "qiblahstats_ax5", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-11 the bearing has one decimal and the compass point; the distance is whole kilometres with a unit")
    func formatting() {
        #expect(stats().bearingText(locale: locale) == "54.6° NE")
        #expect(stats().distanceText(locale: locale) == "10,496\u{00A0}km")
    }

    @Test("G2-11 numbers follow the locale: French Canadian uses a comma and a space")
    func formattingFollowsTheLocale() {
        let french = Locale(identifier: "fr_CA")
        let distance = stats().distanceText(locale: french)
        #expect(stats().bearingText(locale: french).hasPrefix("54,6"))
        #expect(distance.contains("10") && distance.contains("496"))
        #expect(!distance.contains("10,496"))
    }

    private func hasBreakableSpace(_ text: String) -> Bool { text.unicodeScalars.contains("\u{0020}") }

    @Test("G2-48 the distance never contains an ordinary space, in en_CA and fr_CA: the number and unit stay together")
    func distanceHasNoBreakableSpace() {
        for identifier in ["en_CA", "fr_CA"] {
            let distance = stats().distanceText(locale: Locale(identifier: identifier))
            #expect(!hasBreakableSpace(distance), "\(identifier): \(distance.unicodeScalars.map(\.value))")
            #expect(distance.unicodeScalars.contains { $0 == "\u{00A0}" || $0 == "\u{202F}" }, "\(identifier)")
        }
        // Real controls: a string with U+0020 fails the check and one with U+00A0 passes it.
        #expect(hasBreakableSpace("10,496 km"))
        #expect(!hasBreakableSpace("10,496\u{00A0}km"))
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

    @Test("G2-71 a probe word 0.3 pt over its column stacks the strip; one that fits, or is within 0.01 pt, does not")
    func probeOverflowUsesTheSharedTolerance() {
        let column: CGFloat = 100
        func stacks(probe: CGFloat) -> Bool {
            QiblahStatsLayout.stacks(probeWidths: [probe], cellInset: 0, column: column, alwaysStacked: false)
        }
        #expect(stacks(probe: column + 0.3))
        #expect(!stacks(probe: column))
        #expect(!stacks(probe: column + QiblahProbeFit.tolerance / 2))
        // The mini card's layout uses the same tolerance.
        #expect(QiblahMiniBearingLayout.stacks(
            dialWidth: 0, spacing: 0, probeWidth: column + 0.3, available: column, alwaysStacked: false
        ))
        #expect(QiblahProbeFit.tolerance == 0.01)
    }

    @Test("A11Y-3 each cell is one element that says what it is in words, with the direction spelled out")
    func labels() {
        let labels = stats().cellLabels(locale: locale)
        #expect(labels.count == 3)
        #expect(labels[0] == "Qiblah, 54.6 degrees from north, north-east")
        #expect(labels[1] == "Makkah, 10,496\u{00A0}km away")
        #expect(labels[2] == "From Toronto, approximate")
    }

    @Test("G2-11 every compass point is printed as letters and spoken as words")
    func compassPoints() {
        #expect(CompassPoint.allCases.map(\.abbreviation) == ["N", "NE", "E", "SE", "S", "SW", "W", "NW"])
        #expect(CompassPoint.allCases.map(\.spokenName) == [
            "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west",
        ])
    }

    @Test("G2-30 a bearing that rounds to 360.0 shows and says 0.0")
    func bearingRoundingUp() {
        let wrapped = QiblahStats(
            bearingDegrees: 359.96, direction: .north, distanceKm: Samples.qiblahDistanceKm,
            // A made-up word, not a place: a real place is not paired with numbers that are not its own.
            placeName: Samples.qiblahLongWord, placeNote: Samples.qiblahPlaceNote
        )
        #expect(wrapped.bearingText(locale: locale) == "0.0° N")
        #expect(wrapped.cellLabels(locale: locale)[0] == "Qiblah, 0.0 degrees from north, north")
    }
}
