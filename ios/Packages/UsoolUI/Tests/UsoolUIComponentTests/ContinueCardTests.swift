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

    @Test func theCardMeetsA44PointTarget() {
        #expect(ContinueCard.minimumHeight >= 44)
    }

    // Design

    @Test func pressedDimsTo082() {
        #expect(PressableSurfaceStyle.opacity(isPressed: true) == 0.82)
        #expect(PressableSurfaceStyle.opacity(isPressed: false) == 1)
    }

    @Test func theCardIsAStandardCardWith20PointRadius() {
        #expect(ContinueCard.cornerRadius == UsoolRadius.xl)
    }
}
