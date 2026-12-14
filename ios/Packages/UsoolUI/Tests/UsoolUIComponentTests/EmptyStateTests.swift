import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("EmptyState")
struct EmptyStateTests {
    private typealias Samples = PreviewSamples

    private func face(
        _ image: String = "location",
        title: String = Samples.emptyNoLocationTitle,
        message: String = Samples.emptyNoLocationBody,
        action: String? = Samples.emptyNoLocationPrimaryAction,
        secondary: String? = Samples.emptyNoLocationSecondaryAction,
        pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        EmptyStateFace(
            systemImage: image, title: Samples.resource(title), message: Samples.resource(message),
            actionTitle: action.map(Samples.resource), secondaryTitle: secondary.map(Samples.resource),
            isPressed: pressed, isEnabled: enabled
        )
    }

    private func state(
        primary: StateAction? = nil, secondary: StateAction? = nil, title: String = Samples.emptyNoLocationTitle,
        message: String = Samples.emptyNoLocationBody
    ) -> EmptyState {
        EmptyState(
            systemImage: "location", title: Samples.resource(title), message: Samples.resource(message),
            action: primary, secondaryAction: secondary
        )
    }

    private func primary(isEnabled: Bool = true, taps: @escaping () -> Void = {}) -> StateAction {
        StateAction(
            title: Samples.resource(Samples.emptyNoLocationPrimaryAction), isEnabled: isEnabled, perform: taps
        )
    }

    private func secondary(isEnabled: Bool = true, taps: @escaping () -> Void = {}) -> StateAction {
        StateAction(
            title: Samples.resource(Samples.emptyNoLocationSecondaryAction), isEnabled: isEnabled, perform: taps
        )
    }

    private var variants: some View {
        VStack(spacing: 24) {
            face()
            face(secondary: nil)
            face(
                "person.3", title: Samples.emptyCircleNoPartnersTitle, message: Samples.emptyCircleNoPartnersBody,
                action: nil, secondary: nil
            )
        }
        .padding(20)
    }

    private var states: some View {
        VStack(spacing: 24) {
            face(pressed: true)
            face(enabled: false)
        }
        .padding(20)
    }

    // Snapshots

    @Test func twoActionsOneActionAndNoneAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "emptystate_variants", devices: [.iPhone17, .iPhoneSE])
    }

    /// Three variants one above the other are taller than the renderer's PNG limit at AX5 on the narrow width, so
    /// AX5 shows the two ends: two actions, and none.
    @Test func holdsAtAX5OnBothWidths() {
        let ends = VStack(spacing: 24) {
            face()
            face(
                "person.3", title: Samples.emptyCircleNoPartnersTitle, message: Samples.emptyCircleNoPartnersBody,
                action: nil, secondary: nil
            )
        }
        .padding(20)
        assertSnapshot(of: ends, name: "emptystate_ends", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedAndDisabledActionsAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "emptystate_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsWithTwoActions() {
        let view = state(primary: primary(), secondary: secondary()).padding(20)
        assertSnapshot(of: view, name: "emptystate_real", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theLongestStringInSection77AtAX5OnBothWidths() {
        let view = face(
            "person.3", title: Samples.emptyMentorTitle, message: Samples.emptyMentorBody,
            action: Samples.emptyMentorAction, secondary: nil
        )
        .padding(20)
        assertSnapshot(of: view, name: "emptystate_longest", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle: the widest word as the only text must not make the rendered view taller than a
    // one-letter word does, at AX5 on 375 pt.

    private func growth(
        word: String, title: Bool = false, message: Bool = false, action: Bool = false, secondary: Bool = false
    ) -> CGFloat {
        WordFit.heightGrowth(ofWord: word) { text in
            face(
                title: title ? text : "x", message: message ? text : "x", action: action ? text : "x",
                secondary: secondary ? text : "x"
            )
            .padding(20)
        }
    }

    @Test func theLongestStringsInSection77KeepTheirWordsWholeAtAX5OnTheNarrowWidth() {
        let messages = [
            Samples.errorCompassMagneticBody, Samples.emptyCircleNoPartnersBody, Samples.emptyMentorBody,
            Samples.emptyNoLocationBody,
        ]
        #expect(messages.max { $0.count < $1.count } == Samples.emptyMentorBody)  // the longest in 09 section 7.7
        for text in messages {
            let widest = WordFit.widestWord(in: text, style: .bodyS, textSize: .ax5).word
            #expect(growth(word: widest, message: true) == 0, "\(widest)")
        }
        let titles = [
            Samples.emptyCircleNoPartnersTitle, Samples.emptyCircleNoLocationTitle, Samples.emptyPathDoneTitle,
        ]
        for text in titles {
            let widest = WordFit.widestWord(in: text, style: .headline, textSize: .ax5).word
            #expect(growth(word: widest, title: true) == 0, "\(widest)")
        }
        let actions = [
            Samples.emptyNoLocationPrimaryAction, Samples.emptyNoLocationSecondaryAction, Samples.emptyPathDoneAction,
            Samples.emptyMentorAction,
        ]
        for text in actions {
            let widest = WordFit.widestWord(in: text, style: .bodyS, weight: .bold, textSize: .ax5).word
            #expect(growth(word: widest, action: true) == 0, "\(widest)")
            #expect(growth(word: widest, secondary: true) == 0, "\(widest)")
        }
    }

    @Test func aWordWiderThanTheViewDoesGrowIt() {  // positive control for the test above
        let wide = String(repeating: "W", count: 60)
        #expect(growth(word: wide, message: true) > 0)
        #expect(growth(word: wide, title: true) > 0)
        #expect(growth(word: wide, action: true) > 0)
    }

    // Behaviour: each action runs its own closure, and only when enabled

    @Test func eachActionRunsItsOwnClosureWhenEnabledAndNeitherWhenDisabled() {
        var first = 0
        var second = 0
        let live = state(primary: primary { first += 1 }, secondary: secondary { second += 1 })
        live.triggerAction()
        #expect((first, second) == (1, 0))
        live.triggerSecondaryAction()
        #expect((first, second) == (1, 1))
        let off = state(
            primary: primary(isEnabled: false) { first += 1 }, secondary: secondary(isEnabled: false) { second += 1 }
        )
        off.triggerAction()
        off.triggerSecondaryAction()
        #expect((first, second) == (1, 1))
    }

    @Test func aMissingSecondaryActionNeverFiresThePrimaryOne() {
        var taps = 0
        let single = state(primary: primary { taps += 1 })
        single.triggerSecondaryAction()
        #expect(taps == 0)
        single.triggerAction()  // positive control: the primary does fire
        #expect(taps == 1)
    }

    // Accessibility, read off the view

    @Test func theTitleIsTheHeaderAndTheIconIsHiddenFromVoiceOver() {
        let probe = ViewProbe(state(primary: primary()))
        #expect(probe.hasHeader(containing: Samples.emptyNoLocationTitle))
        #expect(!probe.hasHeader(containing: Samples.emptyNoLocationBody))
        #expect(probe.everyImageIsHidden)
    }

    @Test func eachActionIsAButtonAndTheDisabledStateIsReadOffTheView() {
        let both = ViewProbe(state(primary: primary(), secondary: secondary()))
        #expect(both.buttons.count == 2)
        #expect(both.button(titled: Samples.emptyNoLocationPrimaryAction)?.isDisabled == false)
        #expect(both.button(titled: Samples.emptyNoLocationSecondaryAction)?.isDisabled == false)
        let off = ViewProbe(state(primary: primary(isEnabled: false), secondary: secondary(isEnabled: false)))
        #expect(off.button(titled: Samples.emptyNoLocationPrimaryAction)?.isDisabled == true)
        #expect(off.button(titled: Samples.emptyNoLocationSecondaryAction)?.isDisabled == true)
        #expect(ViewProbe(state()).buttons.isEmpty)
        #expect(ViewProbe(state(primary: primary())).buttons.count == 1)
    }

    @Test func eachActionIsAtLeast44PointsTallAndTheTwoAreEightPointsApart() {
        for variant in [UsoolButton.Variant.primary, .secondary] {
            let height = HostedSize.size(
                of: StateActionButton(action: primary(), variant: variant), width: SnapshotDevice.iPhoneSE.width
            ).height
            #expect(height >= 44, "\(variant) is \(height) pt tall")
        }
        #expect(EmptyStateMetrics.buttonSpacing >= 8)
    }

    @Test func textMeetsContrast() {
        #expect(Contrast.ratio(EmptyStateMetrics.messageColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(EmptyStateMetrics.titleColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(EmptyStateMetrics.iconColor, EmptyStateMetrics.iconFill) >= 3)
    }
}
