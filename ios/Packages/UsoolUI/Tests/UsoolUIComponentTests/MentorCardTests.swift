import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("MentorCard")
struct MentorCardTests {
    private typealias Samples = PreviewSamples

    private func face(
        secondary: String? = Samples.emptyMentorAction, pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        MentorCardFace(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primaryTitle: Samples.resource(Samples.emptyMentorAction),
            secondaryTitle: secondary.map(Samples.resource), isPressed: pressed, isEnabled: enabled
        )
    }

    private func card(isEnabled: Bool = true, taps: @escaping () -> Void = {}) -> MentorCard {
        MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primary: StateAction(
                title: Samples.resource(Samples.emptyMentorAction), isEnabled: isEnabled, perform: taps
            ),
            secondary: StateAction(
                title: Samples.resource(Samples.emptyCircleNoLocationAction), isEnabled: isEnabled, perform: taps
            )
        )
    }

    private var variants: some View {
        VStack(spacing: 16) {
            face(secondary: nil)
            face()
        }
        .padding(20)
    }

    private var states: some View {
        VStack(spacing: 16) {
            face(pressed: true)
            face(enabled: false)
        }
        .padding(20)
    }

    // Snapshots

    @Test func oneActionAndTwoActionsAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "mentorcard_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: variants, name: "mentorcard_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedAndDisabledActionsAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "mentorcard_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsWithItsActions() {
        assertSnapshot(of: card().padding(20), name: "mentorcard_real", devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle

    @Test func theLongestStringInSection77FitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let cardWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * CardVariant.feature.padding
        let body = WordFit.widestWord(in: Samples.emptyMentorBody, style: .bodyS, textSize: .ax5)
        #expect(body.width <= cardWidth, "\(body.word) is \(body.width) pt in \(cardWidth) pt")
        let title = WordFit.widestWord(in: Samples.emptyMentorTitle, style: .headline, textSize: .ax5)
        #expect(title.width <= cardWidth, "\(title.word) is \(title.width) pt in \(cardWidth) pt")
        let buttonWidth = cardWidth - 2 * MentorCardMetrics.buttonTextInset
        for action in [Samples.emptyMentorAction, Samples.emptyCircleNoLocationAction] {
            let widest = WordFit.widestWord(in: action, style: .bodyS, weight: .bold, textSize: .ax5)
            #expect(widest.width <= buttonWidth, "\(widest.word) is \(widest.width) pt in \(buttonWidth) pt")
        }
    }

    // Behaviour

    @Test func eachActionRunsItsOwnClosure() {
        var primary = 0
        var secondary = 0
        let view = MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primary: StateAction(title: Samples.resource(Samples.emptyMentorAction), perform: { primary += 1 }),
            secondary: StateAction(
                title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: { secondary += 1 }
            )
        )
        view.triggerPrimary()
        #expect((primary, secondary) == (1, 0))
        view.triggerSecondary()
        #expect((primary, secondary) == (1, 1))
    }

    @Test func disabledActionsBlockTheirClosures() {
        var taps = 0
        let view = card(isEnabled: false, taps: { taps += 1 })
        view.triggerPrimary()
        view.triggerSecondary()
        #expect(taps == 0)
    }

    @Test func withoutASecondaryActionNothingFiresForIt() {
        var taps = 0
        MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            primary: StateAction(title: Samples.resource(Samples.emptyMentorAction), perform: { taps += 1 })
        ).triggerSecondary()
        #expect(taps == 0)
    }

    // Accessibility

    @Test func theTitleCarriesTheHeaderTrait() {
        #expect(MentorCard.titleTraits.contains(.isHeader))
    }

    @Test func actionsAreAtLeast44PointsTallAndEightPointsApart() {
        #expect(UsoolButton.Variant.secondary.height >= 44)
        #expect(MentorCardMetrics.actionSpacing >= 8)
    }

    @Test func textMeetsContrastOnTheBlackCard() {
        let black = CardVariant.feature.fill
        #expect(Contrast.ratio(MentorCardMetrics.titleColor, black) >= 4.5)
        #expect(Contrast.ratio(MentorCardMetrics.messageColor, black) >= 4.5)
        let button = UsoolButton.Variant.secondary
        #expect(Contrast.ratio(button.foreground, button.fill ?? black) >= 4.5)
    }

    @Test func pressedDimsTo082() {
        #expect(UsoolButtonStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
    }
}
