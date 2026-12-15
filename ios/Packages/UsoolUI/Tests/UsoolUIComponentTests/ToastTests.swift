import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("Toast")
struct ToastTests {
    private typealias Samples = PreviewSamples

    private func face(
        _ variant: Toast.Variant, message: String, action: String? = nil, pressed: Bool = false, enabled: Bool = true
    ) -> some View {
        ToastFace(
            variant: variant, message: Samples.resource(message), actionTitle: action.map(Samples.resource),
            isPressed: pressed, isEnabled: enabled
        )
    }

    private func toast(
        _ variant: Toast.Variant = .success, action: StateAction? = nil, onDismiss: @escaping () -> Void = {},
        announce: @escaping (String) -> Void = { _ in }
    ) -> Toast {
        Toast(
            variant: variant, message: Samples.resource(Samples.toastSuccessMessage), action: action,
            onDismiss: onDismiss, announce: announce
        )
    }

    private func undo(isEnabled: Bool = true, perform: @escaping () -> Void = {}) -> StateAction {
        StateAction(title: Samples.resource(Samples.toastUndoAction), isEnabled: isEnabled, perform: perform)
    }

    private var variants: some View {
        VStack(spacing: 16) {
            face(.success, message: Samples.toastSuccessMessage, action: Samples.toastUndoAction)
            face(.success, message: Samples.toastSuccessMessage)
            face(.info, message: Samples.toastInfoMessage)
        }
        .padding(20)
    }

    private var states: some View {
        VStack(spacing: 16) {
            face(.success, message: Samples.toastSuccessMessage, action: Samples.toastUndoAction, pressed: true)
            face(.success, message: Samples.toastSuccessMessage, action: Samples.toastUndoAction, enabled: false)
        }
        .padding(20)
    }

    // Snapshots

    @Test func successInfoAndTheUndoActionAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "toast_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: variants, name: "toast_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedAndDisabledActionAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "toast_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theRealViewDrawsWithItsAction() {
        assertSnapshot(
            of: toast(action: undo()).padding(20), name: "toast_real", devices: [.iPhone17, .iPhoneSE]
        )
    }

    // No word breaks in the middle

    @Test func theLongestToastTextFitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let textWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * ToastMetrics.padding
            - 2 * ToastMetrics.borderWidth
        for message in [Samples.toastSuccessMessage, Samples.toastInfoMessage] {
            let widest = WordFit.widestWord(in: message, style: .bodyS, textSize: .ax5)
            #expect(widest.width <= textWidth, "\(widest.word) is \(widest.width) pt in \(textWidth) pt")
        }
        let action = WordFit.widestWord(in: Samples.toastUndoAction, style: .bodyS, weight: .bold, textSize: .ax5)
        #expect(action.width <= textWidth - 2 * StateActionMetrics.horizontalPadding)
    }

    // The five-second lifetime belongs to the screen; PRD 6.3 gives the value ("Undo snackbar for 5 s")

    @Test func theUndoLifetimeIsFiveSeconds() {
        #expect(Toast.undoLifetime == .seconds(5))
    }

    // Behaviour

    @Test func theActionRunsItsClosureThenReportsDismissal() {
        var events: [String] = []
        let view = toast(action: undo { events.append("undo") }, onDismiss: { events.append("dismissed") })
        view.triggerAction()
        #expect(events == ["undo", "dismissed"])
    }

    @Test func aDisabledActionDoesNothingAndDoesNotDismiss() {
        var events: [String] = []
        let view = toast(
            action: undo(isEnabled: false) { events.append("undo") }, onDismiss: { events.append("dismissed") }
        )
        view.triggerAction()
        #expect(events.isEmpty)
    }

    @Test func withoutAnActionNothingFiresWhenTheActionIsTriggered() {
        var events: [String] = []
        toast(onDismiss: { events.append("dismissed") }).triggerAction()
        #expect(events.isEmpty)
    }

    // Reduce Motion

    @Test func reduceMotionChoosesNoMovementAndNoReduceMotionSlidesAndFades() {
        #expect(Toast.entrance(reduceMotion: true) == .none)
        #expect(Toast.entrance(reduceMotion: false) == .slideAndFade)
        #expect(Toast.animation(reduceMotion: true) == nil)
        #expect(Toast.animation(reduceMotion: false) != nil)
    }

    @Test func theViewAppliesThePureFunctionsChoiceOfTransition() {
        let reduced = ViewProbe(toast().content(reduceMotion: true)).transitions
        let normal = ViewProbe(toast().content(reduceMotion: false)).transitions
        let none = ViewProbe(Text(verbatim: "x").transition(.identity)).transitions
        let slide = ViewProbe(
            Text(verbatim: "x").transition(.move(edge: .bottom).combined(with: .opacity))
        ).transitions
        #expect(reduced.count == 1 && normal.count == 1)
        #expect(reduced == none)
        #expect(normal == slide)
        #expect(reduced != normal)
    }

    // Accessibility

    @Test func theMessageIsAnnouncedWhenTheToastAppears() {
        var announced: [String] = []
        let probe = ViewProbe(toast(announce: { announced.append($0) }))
        #expect(probe.appearActions.count == 1)
        probe.appearActions.forEach { $0() }
        #expect(announced == [Samples.toastSuccessMessage])
    }

    @Test func aChangedMessageIsAnnouncedToo() {
        var announced: [String] = []
        let probe = ViewProbe(toast(announce: { announced.append($0) }))
        #expect(probe.stringChangeActions.count == 1)
        probe.stringChangeActions.forEach { $0(Samples.toastSuccessMessage, Samples.toastInfoMessage) }
        #expect(announced == [Samples.toastInfoMessage])
    }

    @Test func theIconIsDecorativeAndEachVariantHasItsOwnShape() {
        for variant in Toast.Variant.allCases {
            let probe = ViewProbe(
                Toast(variant: variant, message: Samples.resource(Samples.toastInfoMessage), onDismiss: {})
            )
            #expect(probe.everyImageIsHidden, "\(variant) icon should be hidden from VoiceOver")
        }
        #expect(Toast.Variant.success.symbol != Toast.Variant.info.symbol)
    }

    @Test func theMessageIsReadAndTheActionIsAButtonOnlyWhenThereIsOne() {
        let withAction = ViewProbe(toast(action: undo()))
        #expect(withAction.texts.contains(Samples.toastSuccessMessage))
        #expect(withAction.button(titled: Samples.toastUndoAction) != nil)
        let without = ViewProbe(toast())
        #expect(without.texts.contains(Samples.toastSuccessMessage))
        #expect(without.buttons.isEmpty)
    }

    @Test func aDisabledActionIsDisabledForAssistiveTechnologyToo() {
        #expect(ViewProbe(toast(action: undo())).button(titled: Samples.toastUndoAction)?.isDisabled == false)
        #expect(
            ViewProbe(toast(action: undo(isEnabled: false))).button(titled: Samples.toastUndoAction)?.isDisabled
                == true
        )
    }

    @Test func theActionIsAtLeast44PointsTallAndEightPointsFromTheMessage() {
        let height = HostedSize.size(
            of: StateActionButton(action: undo(), variant: Toast.actionVariant), width: 200
        ).height
        #expect(height >= 44, "the action is \(height) pt tall")
        #expect(ToastMetrics.spacing >= 8)
    }

    @Test func textMeetsContrastOnTheToastFill() {
        #expect(Contrast.ratio(ToastMetrics.textColor, ToastMetrics.fill) >= 4.5)
        for variant in Toast.Variant.allCases {
            #expect(Contrast.ratio(variant.iconColor, ToastMetrics.fill) >= 3)
        }
        let action = Toast.actionVariant
        #expect(Contrast.ratio(action.foreground, ToastMetrics.fill) >= 4.5)
    }

    @Test func pressedDimsTo082() {
        #expect(UsoolButtonStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
    }
}
