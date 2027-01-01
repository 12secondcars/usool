import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// A term with its Arabic (H-64 (b), Josh, 1 Jan 2027): `Lesson.dc.html`'s dimension cards put the Arabic in a 52 pt
/// green tile at the card's left, beside the name, its gloss and the text.
@MainActor
@Suite("ArabicTermCard")
struct ArabicTermCardTests {
    private let card = ArabicTermCard(
        arabic: PreviewSamples.termIslam, name: "Term", gloss: "its gloss",
        text: "A line or two about the term, as the lesson gives it."
    )

    @Test func theCardAtDefaultAndAX3() {
        assertSnapshot(of: card.padding(20), name: "arabic_term_card")
    }

    @Test func theCardStacksAndWrapsAtAX5() {
        assertSnapshot(of: card.padding(20), name: "arabic_term_card", sizes: [.ax5])
    }

    @Test func theArabicSitsInA52PointGreenTileAtTheLeft() throws {
        let probe = try #require(PixelProbe(card.frame(width: 350)))
        let tile = try #require(probe.box(of: .init(UsoolColor.Surface.greenTint), tolerance: 2), "no tile")
        #expect(abs(tile.width - ArabicTermCard.tileSize) <= 1 && abs(tile.height - ArabicTermCard.tileSize) <= 1,
                "tile \(tile.size)")
        // The frame's 16 pt inside the card's edge (and its 1 pt border).
        let cardBox = try #require(probe.box(of: .init(UsoolColor.Surface.card), tolerance: 1), "no card")
        #expect(tile.minX - cardBox.minX <= UsoolSpace.scale[8] + 2, "the tile \(tile) is not left in \(cardBox)")
        let arabic = try #require(probe.box(of: .init(UsoolColor.Green.s700), tolerance: 30), "no green Arabic")
        #expect(tile.contains(arabic), "the Arabic \(arabic) is outside the tile \(tile)")
        let text = try #require(probe.box(of: .init(UsoolColor.Text.primary), tolerance: 30), "no name")
        #expect(text.minX >= tile.maxX, "the name \(text) is not beside the tile \(tile)")
    }

    @Test func theArabicMeetsContrastOnTheTile() {
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.greenTint) >= 4.5)
    }
}
