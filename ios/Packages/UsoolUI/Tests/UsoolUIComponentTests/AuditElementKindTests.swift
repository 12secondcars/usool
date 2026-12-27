import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-75. The accessibility audit takes an element of no kind (no trait) for a control, and reports it as a "hit area
/// too small" when it is under 44 pt. Anything that is read and not pressed says what it is.
@MainActor
@Suite("Audit element kinds")
struct AuditElementKindTests {
    private typealias Samples = PreviewSamples

    @Test func unitBlocksAreAPictureWithATextAlternative() throws {
        let nodes = accessibilityNodes(of: UnitBlocks(units: 4, firstTwoAloud: true).padding(20))
        let blocks = try #require(nodes.first { $0.label == "4 units, first two aloud" })
        #expect(blocks.traits.contains(.image))
        #expect(!blocks.traits.contains(.button))
    }

    @Test func theOpeningLoadingBarIsStatusTextAndNotAControl() throws {
        let bar = OpeningLoadingBar(label: Samples.openingLoadingLabel, reduceMotion: true)
        let nodes = accessibilityNodes(of: bar.padding(20))
        let node = try #require(nodes.first { $0.label == Samples.openingLoadingLabel })
        #expect(node.traits.contains(.staticText))
        #expect(!node.traits.contains(.button))
    }

    @Test func fastingRowsAreReadAsText() throws {
        let card = FastingCard(
            title: Samples.fastingTitle,
            suhurEnds: .init(
                label: Samples.fastingSuhurLabel, value: Samples.fastingSuhur, spokenValue: Samples.fastingSuhurSpoken
            ),
            iftar: .init(
                label: Samples.fastingIftarLabel, value: Samples.fastingIftar, spokenValue: Samples.fastingIftarSpoken
            ),
            length: .init(
                label: Samples.fastingLengthLabel, value: Samples.fastingLength,
                spokenValue: Samples.fastingLengthSpoken
            ),
            note: Samples.fastingNote
        )
        let nodes = accessibilityNodes(of: card.padding(20))
        let rows = nodes.filter { $0.label?.hasPrefix(Samples.fastingSuhurLabel) == true }
        let row = try #require(rows.first)
        #expect(row.traits.contains(.staticText))
        #expect(!row.traits.contains(.button))
    }
}
