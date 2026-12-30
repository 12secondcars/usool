import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ErrorInline")
struct ErrorInlineTests {
    private typealias Samples = PreviewSamples

    private func face(
        title: String? = Samples.errorTimesFailedTitle,
        message: String = Samples.errorTimesFailedBody,
        retry: String? = Samples.errorTimesFailedAction,
        pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        ErrorInlineFace(
            title: title.map(Samples.resource), message: Samples.resource(message),
            retryTitle: retry.map(Samples.resource), isPressed: pressed, isEnabled: enabled
        )
    }

    private func inline(
        title: String? = Samples.errorTimesFailedTitle, retry: StateAction? = nil
    ) -> ErrorInline {
        ErrorInline(
            title: title.map(Samples.resource), message: Samples.resource(Samples.errorTimesFailedBody), retry: retry
        )
    }

    private func retry(isEnabled: Bool = true, taps: @escaping () -> Void = {}) -> StateAction {
        StateAction(title: Samples.resource(Samples.errorTimesFailedAction), isEnabled: isEnabled, perform: taps)
    }

    private var variants: some View {
        VStack(spacing: 16) {
            face()
            face(title: nil, message: Samples.errorCompassMagneticBody, retry: Samples.errorCompassMagneticAction)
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

    @Test func withAndWithoutATitleAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "errorinline_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: variants, name: "errorinline_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedAndDisabledRetryAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "errorinline_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsWithItsRetry() {
        let view = inline(retry: retry()).padding(20)
        assertSnapshot(of: view, name: "errorinline_real", devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle, measured on the rendered view at AX5 on 375 pt

    private func growth(word: String, title: Bool = false, message: Bool = false, action: Bool = false) -> CGFloat {
        WordFit.heightGrowth(ofWord: word) { text in
            face(
                title: title ? text : "x", message: message ? text : "x", retry: action ? text : "x"
            )
            .padding(20)
        }
    }

    @Test func theWidestWordsKeepTheirLinesWholeAtAX5OnTheNarrowWidth() {
        for body in [Samples.errorCompassMagneticBody, Samples.errorTimesFailedBody] {
            let widest = WordFit.widestWord(in: body, style: .bodyS, textSize: .ax5).word
            #expect(growth(word: widest, message: true) == 0, "\(widest)")
        }
        let title = WordFit.widestWord(in: Samples.errorTimesFailedTitle, style: .bodyS, weight: .bold, textSize: .ax5)
        #expect(growth(word: title.word, title: true) == 0, "\(title.word)")
        for action in [Samples.errorTimesFailedAction, Samples.errorCompassMagneticAction] {
            let widest = WordFit.widestWord(in: action, style: .bodyS, weight: .bold, textSize: .ax5).word
            #expect(growth(word: widest, action: true) == 0, "\(widest)")
        }
    }

    @Test func aWordWiderThanTheViewDoesGrowIt() {  // positive control for the test above
        let wide = String(repeating: "W", count: 60)
        #expect(growth(word: wide, message: true) > 0)
        #expect(growth(word: wide, title: true) > 0)
    }

    // Behaviour

    @Test func retryRunsItsClosureWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        inline(retry: retry { taps += 1 }).triggerRetry()
        #expect(taps == 1)
        inline(retry: retry(isEnabled: false) { taps += 1 }).triggerRetry()
        #expect(taps == 1)
    }

    @Test func theRetryIsOptional() {
        var taps = 0
        inline().triggerRetry()  // nothing to run, nothing to crash
        #expect(ViewProbe(inline()).buttons.isEmpty)
        // Positive control: with a retry the probe finds its button, and running it counts.
        let withRetry = inline(retry: retry { taps += 1 })
        #expect(ViewProbe(withRetry).button(titled: Samples.errorTimesFailedAction) != nil)
        withRetry.triggerRetry()
        #expect(taps == 1)
    }

    // Accessibility, read off the view

    @Test func theIconIsHiddenAndTheTitleAndMessageAreOneElement() {
        let probe = ViewProbe(inline(retry: retry()))
        #expect(probe.everyImageIsHidden)
        let combined = probe.attachments.filter { $0.behavior?.lowercased().contains("combine") == true }
        #expect(combined.contains {
            $0.texts.contains(Samples.errorTimesFailedTitle) && $0.texts.contains(Samples.errorTimesFailedBody)
        })
        // The retry's title is not part of that element: it is its own button.
        #expect(!combined.contains { $0.texts.contains(Samples.errorTimesFailedAction) })
        #expect(probe.button(titled: Samples.errorTimesFailedAction)?.isDisabled == false)
        #expect(ViewProbe(inline(retry: retry(isEnabled: false))).button(titled: Samples.errorTimesFailedAction)?
            .isDisabled == true)
    }

    @Test func theRetryIsAtLeast44PointsTall() {
        let height = HostedSize.size(
            of: StateActionButton(action: retry(), variant: .secondary), width: SnapshotDevice.iPhoneSE.width
        ).height
        #expect(height >= 44, "the retry is \(height) pt tall")
    }

    @Test func textAndIconMeetContrastOnTheTint() {
        #expect(Contrast.ratio(ErrorInlineMetrics.textColor, ErrorInlineMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(ErrorInlineMetrics.iconColor, ErrorInlineMetrics.fill) >= 3)
    }
}
