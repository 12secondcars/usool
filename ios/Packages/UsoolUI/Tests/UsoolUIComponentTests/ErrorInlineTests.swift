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
        retry: String = Samples.errorTimesFailedAction,
        pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        ErrorInlineFace(
            title: title.map(Samples.resource), message: Samples.resource(message),
            retryTitle: Samples.resource(retry), isPressed: pressed, isEnabled: enabled
        )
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
        let view = ErrorInline(
            title: Samples.resource(Samples.errorTimesFailedTitle),
            message: Samples.resource(Samples.errorTimesFailedBody),
            retry: StateAction(title: Samples.resource(Samples.errorTimesFailedAction), perform: {})
        )
        .padding(20)
        assertSnapshot(of: view, name: "errorinline_real", devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle

    @Test func theLongestErrorTextFitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let textWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * ErrorInlineMetrics.padding
        for body in [Samples.errorCompassMagneticBody, Samples.errorTimesFailedBody] {
            let widest = WordFit.widestWord(in: body, style: .bodyS, textSize: .ax5)
            #expect(widest.width <= textWidth, "\(widest.word) is \(widest.width) pt in \(textWidth) pt")
        }
        let title = WordFit.widestWord(in: Samples.errorTimesFailedTitle, style: .bodyS, weight: .bold, textSize: .ax5)
        #expect(title.width <= textWidth, "\(title.word) is \(title.width) pt in \(textWidth) pt")
    }

    // Behaviour

    @Test func retryRunsItsClosureWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        let make = { (enabled: Bool) in
            ErrorInline(
                title: nil, message: Samples.resource(Samples.errorTimesFailedBody),
                retry: StateAction(
                    title: Samples.resource(Samples.errorTimesFailedAction), isEnabled: enabled,
                    perform: { taps += 1 }
                )
            )
        }
        make(true).triggerRetry()
        #expect(taps == 1)
        make(false).triggerRetry()
        #expect(taps == 1)
    }

    // Accessibility

    @Test func theIconIsDecorativeBecauseTheTextSaysEverything() {
        #expect(ErrorInline.iconIsDecorative)
    }

    @Test func textAndIconMeetContrastOnTheTint() {
        #expect(Contrast.ratio(ErrorInlineMetrics.textColor, ErrorInlineMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(ErrorInlineMetrics.iconColor, ErrorInlineMetrics.fill) >= 3)
        #expect(UsoolButton.Variant.secondary.height >= 44)
    }
}
