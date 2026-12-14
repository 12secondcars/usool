import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("EmptyState")
struct EmptyStateTests {
    private typealias Samples = PreviewSamples

    private func face(
        _ image: String = "location.slash",
        title: String = Samples.emptyNoLocationTitle,
        message: String = Samples.emptyNoLocationBody,
        action: String? = Samples.emptyCircleNoLocationAction,
        pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        EmptyStateFace(
            systemImage: image, title: Samples.resource(title), message: Samples.resource(message),
            actionTitle: action.map(Samples.resource), isPressed: pressed, isEnabled: enabled
        )
    }

    private var variants: some View {
        VStack(spacing: 24) {
            face()
            face(
                "person.3", title: Samples.emptyCircleNoPartnersTitle, message: Samples.emptyCircleNoPartnersBody,
                action: nil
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

    @Test func withAndWithoutAnActionAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "emptystate_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: variants, name: "emptystate_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedAndDisabledActionAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "emptystate_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsWithItsAction() {
        let view = EmptyState(
            systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {})
        )
        .padding(20)
        assertSnapshot(of: view, name: "emptystate_real", devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle

    @Test func theLongestStringInSection77AtAX5OnBothWidths() {
        let view = face(
            "person.3", title: Samples.emptyMentorTitle, message: Samples.emptyMentorBody,
            action: Samples.emptyMentorAction
        )
        .padding(20)
        assertSnapshot(of: view, name: "emptystate_longest", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theLongestStringInSection77FitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let strings = [
            Samples.errorCompassMagneticBody, Samples.emptyCircleNoPartnersBody, Samples.emptyMentorBody,
            Samples.emptyNoLocationBody,
        ]
        #expect(strings.max { $0.count < $1.count } == Samples.emptyMentorBody)  // the longest in 09 section 7.7
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let textWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * EmptyStateMetrics.horizontalPadding
        for string in strings {
            let widest = WordFit.widestWord(in: string, style: .bodyS, textSize: .ax5)
            #expect(widest.width <= textWidth, "\(widest.word) is \(widest.width) pt in \(textWidth) pt")
        }
        let titles = [
            Samples.emptyCircleNoPartnersTitle, Samples.emptyCircleNoLocationTitle, Samples.emptyPathDoneTitle,
        ]
        for title in titles {
            let widest = WordFit.widestWord(in: title, style: .headline, textSize: .ax5)
            #expect(widest.width <= textWidth, "\(widest.word) is \(widest.width) pt in \(textWidth) pt")
        }
    }

    // Behaviour

    @Test func theActionRunsItsClosureWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        let make = { (enabled: Bool) in
            EmptyState(
                systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
                message: Samples.resource(Samples.emptyNoLocationBody),
                action: StateAction(
                    title: Samples.resource(Samples.emptyCircleNoLocationAction), isEnabled: enabled,
                    perform: { taps += 1 }
                )
            )
        }
        make(true).triggerAction()
        #expect(taps == 1)
        make(false).triggerAction()
        #expect(taps == 1)
    }

    @Test func withoutAnActionNothingFires() {
        EmptyState(
            systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody)
        ).triggerAction()
    }

    // Accessibility

    @Test func theTitleCarriesTheHeaderTraitAndTheIconIsDecorative() {
        #expect(EmptyState.titleTraits.contains(.isHeader))
        #expect(EmptyState.iconIsDecorative)
    }

    @Test func theActionHasA44PointTargetAndTextMeetsContrast() {
        #expect(UsoolButton.Variant.primary.height >= 44)
        #expect(Contrast.ratio(EmptyStateMetrics.messageColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(EmptyStateMetrics.titleColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(EmptyStateMetrics.iconColor, EmptyStateMetrics.iconFill) >= 3)
    }

    @Test func pressedDimsTo082() {
        #expect(UsoolButtonStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
    }
}
