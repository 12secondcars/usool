import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// What `BorderedList` and the rows inside it draw, read from rendered pixels (the frames draw one bordered list with
/// hairlines between rows; a row has no chrome of its own).
@MainActor
@Suite("BorderedList")
struct BorderedListTests {
    private typealias Samples = PreviewSamples

    private static let scale = SnapshotSettings.scale
    private static let inset = BorderedListInset.wordsAndNames
    /// The list is drawn 20 pt from the left and the top of the picture.
    private static let origin: CGFloat = 20

    private func render(_ view: some View) throws -> RenderedPixels {
        try #require(RenderedPixels(SnapshotRenderer.render(view)))
    }

    private func emptyRow(_ height: CGFloat = 40) -> some View {
        Color.clear.frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
    }

    private func word(_ sample: PreviewWord, isHighlighted: Bool = false) -> WordCard {
        WordCard(
            transliteration: sample.transliteration, english: sample.english, arabic: sample.arabic,
            definition: sample.definition, isHighlighted: isHighlighted
        )
    }

    private func name(_ sample: PreviewName) -> NameCard {
        NameCard(
            number: sample.number, transliteration: sample.transliteration, arabic: sample.arabic,
            english: sample.english, meaning: sample.meaning
        )
    }

    // MARK: One outer border, a divider between rows

    @Test("a list of three rows draws one outer border and two dividers, and no divider after the last")
    func oneBorderTwoDividers() throws {
        let pixels = try render(
            BorderedList(inset: Self.inset) {
                emptyRow()
                emptyRow()
                emptyRow()
            }.padding(Self.origin)
        )
        let inside = Self.origin + Self.inset + 10
        // Down a column inside the inset: the border at the top and at the bottom, a divider after each of the first
        // two rows and none after the third.
        #expect(pixels.runs(of: UsoolColor.Border.default, column: inside) == 2, "the top and the bottom of the border")
        #expect(pixels.runs(of: UsoolColor.Border.subtle, column: inside) == 2, "two dividers")
        // Along the outer edge there is the border and no divider (a divider stops at the inset).
        let edge = Self.origin + 0.5
        // (Away from the corners, where the curve blends the border into the canvas.)
        let straight = (Self.origin + 25)...(Self.origin + 97)
        #expect(pixels.runs(of: UsoolColor.Border.subtle, column: edge, rows: straight) == 0)
        #expect(pixels.length(of: UsoolColor.Border.default, column: edge, rows: straight) > 70)
        // The first divider sits after the first row, 40 pt below the list's top edge, as wide as the rows.
        let rule = Self.origin + 40 + 0.5
        #expect(pixels.has(UsoolColor.Border.subtle, left: Self.origin + Self.inset + 3, top: rule))
        #expect(!pixels.has(UsoolColor.Border.subtle, left: Self.origin + Self.inset - 3, top: rule))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + Self.inset - 3, top: rule))
    }

    @Test("the list is white, with the standard card's radius, on the canvas")
    func surfaceAndRadius() throws {
        let pixels = try render(BorderedList(inset: Self.inset) { emptyRow() }.padding(Self.origin))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + 30, top: Self.origin + 20))
        // The corner is rounded: the picture's own corner of the list is the canvas, the middle of the edge is not.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin + 0.5, top: Self.origin + 0.5))
        #expect(BorderedList<EmptyView>.cornerRadius == UsoolRadius.xl)
    }

    @Test("the inset is a parameter: 14 pt for words and Names, 16 pt for the Heart screen, each from its frame")
    func insetIsAParameter() throws {
        #expect(BorderedListInset.wordsAndNames == 14)
        #expect(BorderedListInset.heart == 16)
        for inset in [BorderedListInset.wordsAndNames, BorderedListInset.heart] {
            let pixels = try render(
                BorderedList(inset: inset) {
                    emptyRow()
                    emptyRow()
                }.padding(Self.origin)
            )
            let rule = Self.origin + 40 + 0.5
            #expect(pixels.has(UsoolColor.Border.subtle, left: Self.origin + inset + 3, top: rule), "inset \(inset)")
            #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + inset - 3, top: rule), "inset \(inset)")
        }
    }

    // MARK: Rows have no chrome of their own

    /// The band above the first line of text: 12 pt of the row's own padding, where chrome would show.
    private func bandIsCanvas(_ pixels: RenderedPixels) -> Bool {
        let band = 10.0
        for row in 0..<Int(band * Self.scale) {
            for column in stride(from: 0, to: pixels.width, by: 3)
            where !pixels.has(
                UsoolColor.Surface.canvas, left: CGFloat(column) / Self.scale, top: CGFloat(row) / Self.scale
            ) {
                return false
            }
        }
        return true
    }

    @Test("a word row has no border, radius or fill of its own; the list does (positive control)")
    func wordRowHasNoChrome() throws {
        #expect(bandIsCanvas(try render(word(Samples.firstWord))))
        // Positive control: the same band of a list is not canvas, so the check would see chrome.
        #expect(!bandIsCanvas(try render(BorderedList(inset: Self.inset) { word(Samples.firstWord) })))
    }

    @Test("a Name row has no border, radius or fill of its own; the list does (positive control)")
    func nameRowHasNoChrome() throws {
        #expect(bandIsCanvas(try render(name(Samples.firstName))))
        #expect(!bandIsCanvas(try render(BorderedList(inset: Self.inset) { name(Samples.firstName) })))
    }

    @Test("a row is 12 pt taller than its content above and below, and has no side padding")
    func rowPadding() {
        #expect(WordCard.verticalPadding == UsoolSpace.scale[6])
        #expect(NameCard.verticalPadding == UsoolSpace.scale[6])
        #expect(WordCard.verticalPadding == 12)
        // The row is as wide as it is offered: the list's inset is the only padding at the sides.
        let size = LayoutMeasure.size(of: word(Samples.firstWord), width: 300)
        #expect(abs(size.width - 300) < 0.5)
    }

    // MARK: The highlight is on the row, inside the list

    @Test("a highlighted row is tinted across the list, with a 2 pt border, and a plain row is white")
    func highlightTintAndBorder() throws {
        let pixels = try render(
            BorderedList(inset: Self.inset) {
                word(Samples.secondWord)
                word(Samples.firstWord, isHighlighted: true)
                word(Samples.secondWord)
            }.padding(Self.origin)
        )
        let first = LayoutMeasure.size(of: word(Samples.secondWord), width: 362 - 2 * Self.inset).height
        let second = LayoutMeasure.size(of: word(Samples.firstWord), width: 362 - 2 * Self.inset).height
        let middle = Self.origin + first + UsoolDivider.thickness + second / 2
        let plainMiddle = Self.origin + first / 2
        // The border is on the list's edge, 2 pt wide, and the tint runs from edge to edge (over the inset).
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 0.5, top: middle))
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 1.5, top: middle))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: Self.origin + 2.5, top: middle))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: Self.origin + Self.inset / 2, top: middle))
        // A plain row has the list's 1 pt border and the white surface.
        #expect(pixels.has(UsoolColor.Border.default, left: Self.origin + 0.5, top: plainMiddle))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + 1.5, top: plainMiddle))
        #expect(pixels.has(UsoolColor.Surface.card, left: Self.origin + Self.inset / 2, top: plainMiddle))
        // It stops at the list: nothing green outside it, and its height is the row's.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin - 1.5, top: middle))
        let green = pixels.length(of: UsoolColor.Green.s700, column: Self.origin + 1.5)
        #expect(abs(green - second) < 2, "\(green) pt of border for a row \(second) pt tall")
    }

    @Test("the highlighted row's border is clipped to the list's rounded corner where the row is first")
    func highlightIsClippedToTheList() throws {
        let pixels = try render(
            BorderedList(inset: Self.inset) {
                word(Samples.firstWord, isHighlighted: true)
                word(Samples.secondWord)
            }.padding(Self.origin)
        )
        // The row's own corner would be square: the list's corner outside its curve stays the canvas.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin + 0.5, top: Self.origin + 0.5))
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin + 1.5, top: Self.origin + 1.5))
        // The top edge, away from the corner, is the 2 pt border.
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 60, top: Self.origin + 0.5))
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 60, top: Self.origin + 1.5))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: Self.origin + 60, top: Self.origin + 2.5))
    }

    @Test("a highlighted row outside a list draws no border past its own width (the inset is the list's)")
    func highlightOutsideAList() throws {
        let pixels = try render(word(Samples.firstWord, isHighlighted: true).padding(Self.origin))
        let middle = Self.origin + 30
        #expect(pixels.has(UsoolColor.Surface.canvas, left: Self.origin - 1.5, top: middle))
        #expect(pixels.has(UsoolColor.Green.s700, left: Self.origin + 0.5, top: middle))
    }
}
