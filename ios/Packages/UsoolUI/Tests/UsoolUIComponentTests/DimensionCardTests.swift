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

    @Test func theCardMeetsA44PointTarget() {
        #expect(DimensionCard.minimumHeight >= 44)
    }

    // Design

    @Test func theBarIsGoldAndTheCardHas16PointRadius() {
        #expect(DimensionCard.barStyle == .gold)
        #expect(DimensionCard.cornerRadius == UsoolRadius.l)
    }
}
