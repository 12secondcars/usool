import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("DimensionCard")
struct DimensionCardTests {
    private static let dimensions = DimensionCard.samples

    private func face(
        _ index: Int = 0, progress: Double? = nil, pressed: Bool = false
    ) -> DimensionCardFace {
        let item = Self.dimensions[index]
        return DimensionCardFace(
            name: item.name, subLabel: item.sub, progress: progress ?? item.progress, isPressed: pressed
        )
    }

    private func card(_ index: Int = 0, progress: Double? = nil) -> DimensionCard {
        let item = Self.dimensions[index]
        return DimensionCard(name: item.name, subLabel: item.sub, progress: progress ?? item.progress, action: {})
    }

    /// The three side by side, as on Today at regular sizes.
    private var row: some View {
        HStack(alignment: .top, spacing: UsoolSpace.scale[5]) {
            face(0)
            face(1)
            face(2)
        }
        .padding(22)
    }

    /// One under another, as the screen lays them out at accessibility sizes.
    private var column: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            face(0)
            face(1)
            face(2)
        }
        .padding(22)
    }

    // Snapshots

    @Test func threeSideBySideAtDefaultOnBothWidths() {
        assertSnapshot(of: row, name: "dimensioncard_row", sizes: [.standard], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func stackedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: column, name: "dimensioncard_column", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func emptyAndFullBarsAtDefaultAndAX3() {
        assertSnapshot(
            of: VStack(spacing: UsoolSpace.scale[5]) {
                face(0, progress: 0)
                face(1, progress: 1)
            }.padding(22),
            name: "dimensioncard_extremes", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressedStateAtDefault() {
        assertSnapshot(
            of: face(0, pressed: true).padding(22), name: "dimensioncard_pressed", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: column, name: "dimensioncard_column", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // Behaviour

    @Test func tappingTheCardRunsItsActionOnce() {
        var taps = 0
        DimensionCard(name: "Islam", subLabel: "Practice", progress: 0.3, action: { taps += 1 }).trigger()
        #expect(taps == 1)
    }

    // Accessibility

    @Test func thePercentageIsReadInWordsAndNotComputedByTheCard() {
        #expect(card(0).accessibilityProgress == "30 percent")
        #expect(card(1).accessibilityProgress == "55 percent")
        #expect(card(2, progress: 0.104).accessibilityProgress == "10 percent")
        #expect(card(0, progress: 7).accessibilityProgress == "100 percent")
        #expect(card(0, progress: -2).accessibilityProgress == "0 percent")
    }

    @Test func theCardIsOneButtonReadingNameThenSubLabel() {
        #expect(card(0).spokenLabel == "Islam, Practice")
        #expect(card(2).spokenLabel == "Ihsan, Refinement")
        #expect(DimensionCard.traits.contains(.isButton))
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theCardIsAtLeast44PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        let fitted = fittedSize(of: card(0), width: 200, textSize: size)
        #expect(fitted.height >= 44, "\(size): \(fitted)")
        #expect(fitted.width == 200, "\(size): \(fitted)")
    }

    // A word is never broken mid-word. Every label is one word, so a row whose height with all the room it could
    // want equals its height at the phone's width has not wrapped any of them.
    private func threeAcross(_ size: DynamicTypeSize) -> some View {
        row.environment(\.dynamicTypeSize, size)
    }

    private func breaksAWord(_ size: DynamicTypeSize, width: CGFloat) -> Bool {
        fittedSize(of: threeAcross(size), width: width).height > fittedSize(of: threeAcross(size), width: 4000).height
    }

    // Measured, and the reason a screen must not hard-code three across: on a 375 pt phone a word breaks from
    // xxLarge, on 402 pt from xxxLarge, both before the accessibility sizes.
    @Test func threeAcrossBreaksAWordBeforeAccessibilitySizes() {
        #expect(!breaksAWord(.large, width: 375))
        #expect(!breaksAWord(.xLarge, width: 375))
        #expect(breaksAWord(.xxLarge, width: 375))
        #expect(breaksAWord(.xxxLarge, width: 375))
        #expect(!breaksAWord(.xxLarge, width: 402))
        #expect(breaksAWord(.xxxLarge, width: 402))
    }

    // The layout `DimensionCardRow` ships: three across while every word fits, stacked as soon as one would break.
    private func catalogRow(_ size: DynamicTypeSize) -> some View {
        DimensionCardRow {
            face(0)
            face(1)
            face(2)
        }
        .padding(22)
        .environment(\.dynamicTypeSize, size)
    }

    private func stacked(_ size: DynamicTypeSize) -> some View {
        column.environment(\.dynamicTypeSize, size)
    }

    @Test(arguments: [DynamicTypeSize.xSmall, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility3, .accessibility5])
    func theCatalogRowNeverBreaksAWord(size: DynamicTypeSize) {
        for width in [CGFloat(375), 402] {
            let height = fittedSize(of: catalogRow(size), width: width).height
            let unbroken = [
                fittedSize(of: threeAcross(size), width: 4000).height,
                fittedSize(of: stacked(size), width: 4000).height,
            ]
            #expect(
                unbroken.contains { abs($0 - height) < 0.5 }, "\(size) at \(width): \(height), unbroken \(unbroken)"
            )
        }
    }

    @Test func theCatalogRowIsThreeAcrossAtDefaultAndStackedAtXXXLargeOn375() {
        let defaultRow = fittedSize(of: catalogRow(.large), width: 375).height
        #expect(abs(defaultRow - fittedSize(of: threeAcross(.large), width: 4000).height) < 0.5)
        let large = fittedSize(of: catalogRow(.xxxLarge), width: 375).height
        #expect(large > fittedSize(of: threeAcross(.xxxLarge), width: 4000).height)
    }

    // What G3 composes: the real cards, not their faces, so the row is proven to take caller content.
    @Test func theRowTakesTheRealCardsAndKeepsEachOneAFullButton() {
        let row = DimensionCardRow {
            card(0)
            card(1)
            card(2)
        }
        let height = fittedSize(of: row.padding(22), width: 375).height
        let faces = fittedSize(of: catalogRow(.large), width: 375).height
        #expect(abs(height - faces) < 0.5, "cards \(height), faces \(faces)")
    }

    @Test func theCatalogRowAtXXXLargeOnTheNarrowestPhone() {
        assertSnapshot(
            of: catalogRow(.xxxLarge), name: "dimensioncard_row_xxxlarge", sizes: [.standard], devices: [.iPhoneSE]
        )
    }

    // Design, read from what is drawn

    @Test func theBarIsGoldAndTheCardIsWhiteWithTheDefaultBorder() throws {
        let drawn = try #require(PixelProbe(face(0, progress: 1)))
        let barRow = drawn.pointSize.height - UsoolSpace.scale[6] - 2.5
        let bar = drawn.color(x: 30, y: barRow)
        #expect(bar.distance(to: .init(UsoolColor.Brand.gold)) <= 2, "bar \(bar)")
        #expect(bar.distance(to: .init(UsoolColor.Brand.green)) > 20)
        #expect(drawn.color(x: 6, y: drawn.pointSize.height / 2).distance(to: .init(UsoolColor.Surface.card)) <= 2)
        #expect(
            drawn.color(x: 0.5, y: drawn.pointSize.height / 2).distance(to: .init(UsoolColor.Border.default)) <= 2
        )
    }

    // The press and focus shape is the shape the card is drawn in (16 pt corners).
    @Test func theCardIsDrawnInTheShapeThePressAndFocusRingFollow() throws {
        let drawn = try #require(PixelProbe(face(0), background: .black))
        func shape(_ radius: CGFloat) -> some View {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.white)
                .frame(width: drawn.pointSize.width, height: drawn.pointSize.height)
        }
        let pressShape = try #require(PixelProbe(shape(DimensionCard.cornerRadius), background: .black))
        let difference = drawn.cornerDifference(from: pressShape, cornerSize: 10)
        #expect(difference <= 4, "corner pixels differing: \(difference)")
        let other = try #require(PixelProbe(shape(6), background: .black))
        #expect(drawn.cornerDifference(from: other, cornerSize: 10) > 40)
    }
}
