import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ContinueCard")
struct ContinueCardTests {
    private static let kicker = "Continue · Stage 3 Worship"
    private static let title = "Wudu: the ritual washing"
    private static let meta = "Lesson 3 of 13 · 9 steps · about 6 min"

    private func face(
        essential: String? = "Essential", progress: Double = 0.27, pressed: Bool = false
    ) -> ContinueCardFace {
        ContinueCardFace(
            kicker: Self.kicker, essentialLabel: essential, title: Self.title, meta: Self.meta,
            progress: progress, isPressed: pressed
        )
    }

    private func card(essential: String? = "Essential", progress: Double = 0.27) -> ContinueCard {
        ContinueCard(
            kicker: Self.kicker, essentialLabel: essential, title: Self.title, meta: Self.meta,
            progress: progress, action: {}
        )
    }

    private var variants: some View {
        VStack(spacing: UsoolSpace.scale[6]) {
            face()
            face(essential: nil, progress: 0)
            face(essential: nil, progress: 1)
        }
        .padding(22)
    }

    // Snapshots

    @Test func essentialPartialAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: face().padding(22), name: "continuecard_essential", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func noTagNotStartedAndCompleteAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "continuecard_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedStateAtDefault() {
        assertSnapshot(
            of: face(pressed: true).padding(22), name: "continuecard_pressed", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func holdsAtAX5() {
        assertSnapshot(
            of: face().padding(22), name: "continuecard_essential", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func tappingTheCardRunsItsActionOnce() {
        var taps = 0
        ContinueCard(
            kicker: Self.kicker, essentialLabel: nil, title: Self.title, meta: Self.meta, progress: 0.5,
            action: { taps += 1 }
        ).trigger()
        #expect(taps == 1)
    }

    // Accessibility

    @Test func theProgressIsReadInWords() {
        #expect(card(progress: 0.27).accessibilityProgress == "27 percent")
        #expect(card(progress: 0).accessibilityProgress == "0 percent")
        #expect(card(progress: 1).accessibilityProgress == "100 percent")
        #expect(card(progress: 4).accessibilityProgress == "100 percent")
        #expect(card(progress: -1).accessibilityProgress == "0 percent")
    }

    @Test func theWholeCardIsOneElementReadingKickerTagTitleAndMeta() {
        #expect(
            card().spokenLabel == "Continue · Stage 3 Worship, Essential, Wudu: the ritual washing, "
                + "Lesson 3 of 13 · 9 steps · about 6 min"
        )
        #expect(
            card(essential: nil).spokenLabel == "Continue · Stage 3 Worship, Wudu: the ritual washing, "
                + "Lesson 3 of 13 · 9 steps · about 6 min"
        )
        #expect(ContinueCard.traits.contains(.isButton))
    }

    // An empty Essential label is no label: no tag is drawn and nothing is added to the spoken label.
    @Test func anEmptyEssentialLabelSpeaksAndDrawsLikeNone() throws {
        #expect(card(essential: "").spokenLabel == card(essential: nil).spokenLabel)
        let withEmpty = try #require(RenderedPixels(of: face(essential: "").padding(22)))
        let withNone = try #require(RenderedPixels(of: face(essential: nil).padding(22)))
        let withTag = try #require(RenderedPixels(of: face(essential: "Essential").padding(22)))
        #expect(withEmpty.differingShare(from: withNone) == 0)
        // Positive control: a real tag does change the picture and the spoken label.
        #expect(withTag.differingShare(from: withNone) > 0.001)
        #expect(card(essential: "Essential").spokenLabel != card(essential: nil).spokenLabel)
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theCardIsAtLeast44PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        for essential in ["Essential", nil] {
            let fitted = fittedSize(of: card(essential: essential), width: 375, textSize: size)
            #expect(fitted.height >= 44, "\(size): \(fitted)")
            #expect(fitted.width == 375, "\(size): \(fitted)")
        }
    }

    // Design, read from what is drawn

    // The shape the press and focus ring follow is the shape the card is drawn in.
    @Test func theCardIsDrawnInTheShapeThePressAndFocusRingFollow() throws {
        let drawn = try #require(RenderedPixels(of: face(), background: .black))
        let shape = RoundedRectangle(cornerRadius: ContinueCard.cornerRadius, style: .continuous)
            .fill(Color.white)
            .frame(width: drawn.widthInPoints, height: drawn.heightInPoints)
        let pressShape = try #require(RenderedPixels(of: shape, background: .black))
        #expect(drawn.cornerDifference(from: pressShape, cornerSize: 10) <= 4)
        // Positive control: a different radius is told apart.
        let tighter = RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.white)
            .frame(width: drawn.widthInPoints, height: drawn.heightInPoints)
        let other = try #require(RenderedPixels(of: tighter, background: .black))
        #expect(drawn.cornerDifference(from: other, cornerSize: 10) > 40)
    }

    @Test func theCardHasTheStandardCardsCorners() throws {
        // The same radius as `Card`'s standard variant, so the two cannot drift.
        let drawn = try #require(RenderedPixels(of: face(), background: .black))
        let standard = try #require(
            RenderedPixels(
                of: Card { Color.clear.frame(height: drawn.heightInPoints - 32) }, background: .black
            )
        )
        #expect(abs(drawn.heightInPoints - standard.heightInPoints) <= 1)
        #expect(drawn.cornerDifference(from: standard, cornerSize: 10) <= 4)
    }
}
