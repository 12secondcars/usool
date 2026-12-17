import SwiftUI
import UIKit
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("MentorCard")
struct MentorCardTests {
    private typealias Samples = PreviewSamples

    private func face(
        title: String = Samples.emptyMentorTitle, message: String = Samples.emptyMentorBody,
        action: String = Samples.emptyMentorAction, pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        MentorCardFace(
            title: Samples.resource(title), message: Samples.resource(message),
            actionTitle: Samples.resource(action), isPressed: pressed, isEnabled: enabled
        )
    }

    private func card(isEnabled: Bool = true, taps: @escaping () -> Void = {}) -> MentorCard {
        MentorCard(
            title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
            action: StateAction(
                title: Samples.resource(Samples.emptyMentorAction), isEnabled: isEnabled, perform: taps
            )
        )
    }

    private var states: some View {
        VStack(spacing: 16) {
            face(pressed: true)
            face(enabled: false)
        }
        .padding(20)
    }

    // Snapshots

    @Test func theCardAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: face().padding(20), name: "mentorcard_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(
            of: face().padding(20), name: "mentorcard_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressedAndDisabledActionAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "mentorcard_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsWithItsAction() {
        assertSnapshot(of: card().padding(20), name: "mentorcard_real", devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle, measured on the rendered view at AX5 on 375 pt

    private func growth(word: String, title: Bool = false, message: Bool = false, action: Bool = false) -> CGFloat {
        WordFit.heightGrowth(ofWord: word) { text in
            face(
                title: title ? text : "x", message: message ? text : "x", action: action ? text : "x"
            )
            .padding(20)
        }
    }

    @Test func theWidestWordsKeepTheirLinesWholeAtAX5OnTheNarrowWidth() {
        let body = WordFit.widestWord(in: Samples.emptyMentorBody, style: .captionS, textSize: .ax5).word
        #expect(growth(word: body, message: true) == 0, "\(body)")
        let title = WordFit.widestWord(in: Samples.emptyMentorTitle, style: .headline, textSize: .ax5).word
        #expect(growth(word: title, title: true) == 0, "\(title)")
        let action = WordFit.widestWord(
            in: Samples.emptyMentorAction, style: .bodyS, weight: .bold, textSize: .ax5
        ).word
        #expect(growth(word: action, action: true) == 0, "\(action)")
    }

    @Test func aWordWiderThanTheCardDoesGrowIt() {  // positive control for the test above
        let wide = String(repeating: "W", count: 60)
        #expect(growth(word: wide, message: true) > 0)
        #expect(growth(word: wide, action: true) > 0)
    }

    // Layout

    /// The width a view takes when offered `width`, without being forced to it.
    private func takenWidth(_ view: some View, offered width: CGFloat) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view)
        return host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).width
    }

    private func action(width: UsoolButton.Width, drawsBorder: Bool = true) -> some View {
        UsoolButtonBody(
            text: .resource(Samples.resource("x")), variant: MentorCardMetrics.actionVariant, width: width,
            drawsBorder: drawsBorder, isPressed: false, isEnabled: true
        )
    }

    @Test func theActionFillsTheWidthItIsOffered() {
        let card = takenWidth(
            MentorCardFace(
                title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
                actionTitle: Samples.resource("x"), isPressed: false, isEnabled: true
            ),
            offered: 300
        )
        #expect(card == 300)
        let filling = takenWidth(action(width: MentorCardMetrics.actionWidth), offered: 300)
        #expect(filling == 300, "the button takes \(filling) pt of 300")
        // Positive control: the same variant hugging its title takes less.
        let hugging = takenWidth(action(width: .hug), offered: 300)
        #expect(hugging < 300, "the hugging button takes \(hugging) pt")
    }

    /// Pixels in the border's colour, drawn on black so the pill's own white fill is not near it.
    private func borderPixels(_ view: some View) throws -> Int {
        let probe = try #require(PixelProbe(view.padding(8), background: .black))
        return probe.points(near: PixelProbe.RGB(UsoolColor.Border.default), tolerance: 4).count
    }

    @Test func theActionDrawsNoBorderBecauseTheFrameHasNone() throws {
        // Positive control: the same variant on its own draws the border, in pixels of its colour.
        #expect(try borderPixels(action(width: .fill)) > 0)
        let card = MentorCardFace(
            title: Samples.resource("x"), message: Samples.resource("x"), actionTitle: Samples.resource("x"),
            isPressed: false, isEnabled: true
        )
        let theCardsAction = action(
            width: MentorCardMetrics.actionWidth, drawsBorder: MentorCardMetrics.actionDrawsBorder
        )
        #expect(try borderPixels(theCardsAction) == 0)
        #expect(try borderPixels(card) == 0)
    }

    // Behaviour

    @Test func theActionRunsItsClosureWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        card(taps: { taps += 1 }).trigger()
        #expect(taps == 1)
        card(isEnabled: false, taps: { taps += 1 }).trigger()
        #expect(taps == 1)
    }

    // Accessibility, read off the view

    @Test func theTitleIsTheOnlyHeaderAndThereIsExactlyOneButton() {
        let probe = ViewProbe(card())
        #expect(probe.hasHeader(containing: Samples.emptyMentorTitle))
        #expect(!probe.hasHeader(containing: Samples.emptyMentorBody))
        #expect(probe.buttons.count == 1)
        #expect(probe.button(titled: Samples.emptyMentorAction)?.isDisabled == false)
        #expect(ViewProbe(card(isEnabled: false)).button(titled: Samples.emptyMentorAction)?.isDisabled == true)
    }

    @Test func theActionIsAtLeast44PointsTall() {
        let height = HostedSize.size(of: action(width: MentorCardMetrics.actionWidth), width: 300).height
        #expect(height >= 44, "the action is \(height) pt tall")
    }

    @Test func textMeetsContrastOnTheBlackCard() {
        let black = CardVariant.feature.fill
        #expect(Contrast.ratio(MentorCardMetrics.titleColor, black) >= 4.5)
        #expect(Contrast.ratio(MentorCardMetrics.messageColor, black) >= 4.5)
        let button = UsoolButton.Variant.secondary
        #expect(Contrast.ratio(button.foreground, button.fill ?? black) >= 4.5)
    }
}
