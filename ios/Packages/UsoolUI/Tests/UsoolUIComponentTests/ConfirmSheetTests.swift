import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ConfirmSheet")
struct ConfirmSheetTests {
    private typealias Samples = PreviewSamples

    private func sheet(
        onConfirm: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {}
    ) -> ConfirmSheet {
        ConfirmSheet(
            title: Samples.resource(Samples.confirmResetTitle), message: Samples.resource(Samples.confirmResetMessage),
            destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
            cancelTitle: Samples.resource(Samples.confirmCancel), onConfirm: onConfirm, onCancel: onCancel
        )
    }

    private var face: some View {
        ConfirmSheetFace(
            title: Samples.resource(Samples.confirmResetTitle), message: Samples.resource(Samples.confirmResetMessage),
            destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
            cancelTitle: Samples.resource(Samples.confirmCancel)
        )
        .padding(20)
    }

    // Snapshots (of the static stand-in: ImageRenderer cannot draw a system confirmation dialog)

    @Test func theResetConfirmationAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: face, name: "confirmsheet_reset", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: face, name: "confirmsheet_reset", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle

    @Test func theLongestStringFitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let textWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * ConfirmSheetMetrics.padding
        let message = WordFit.widestWord(in: Samples.confirmResetMessage, style: .bodyS, textSize: .ax5)
        #expect(message.width <= textWidth, "\(message.word) is \(message.width) pt in \(textWidth) pt")
        let title = WordFit.widestWord(in: Samples.confirmResetTitle, style: .bodyS, weight: .bold, textSize: .ax5)
        #expect(title.width <= textWidth, "\(title.word) is \(title.width) pt in \(textWidth) pt")
        for button in [Samples.confirmResetDestructive, Samples.confirmCancel] {
            let widest = WordFit.widestWord(in: button, style: .body, weight: .bold, textSize: .ax5)
            #expect(widest.width <= textWidth, "\(widest.word) is \(widest.width) pt in \(textWidth) pt")
        }
    }

    // What the real dialog is built from

    @Test func theDestructiveActionHasTheDestructiveRoleAndTheCancelActionTheCancelRole() {
        let probe = ViewProbe(sheet().actions())
        #expect(probe.buttons.count == 2)
        #expect(probe.button(titled: Samples.confirmResetDestructive)?.role == .destructive)
        #expect(probe.button(titled: Samples.confirmCancel)?.role == .cancel)
        #expect(probe.buttons.allSatisfy { !$0.isDisabled })
    }

    @Test func theViewModifierPutsTheSheetOnAConfirmationDialog() {
        let withDialog = ViewProbe(
            Text(verbatim: "Screen").confirmSheet(isPresented: .constant(false), sheet())
        )
        let without = ViewProbe(Text(verbatim: "Screen"))
        #expect(withDialog.typeNames.contains { $0.contains("ConfirmationDialog") })
        #expect(!without.typeNames.contains { $0.contains("ConfirmationDialog") })
    }

    @Test func confirmingRunsOnlyTheConfirmClosureAndCancellingOnlyTheCancelClosure() {
        var events: [String] = []
        let value = sheet(onConfirm: { events.append("confirm") }, onCancel: { events.append("cancel") })
        value.confirm()
        #expect(events == ["confirm"])
        value.cancel()
        #expect(events == ["confirm", "cancel"])
    }

    // Accessibility

    @Test func theStandInsTitleIsAHeaderAndItsDestructiveRowShowsItsWords() {
        let probe = ViewProbe(face)
        #expect(probe.hasHeader(containing: Samples.confirmResetTitle))
        #expect(probe.texts.contains(Samples.confirmResetDestructive))
    }

    @Test func textMeetsContrastOnTheStandIn() {
        #expect(Contrast.ratio(ConfirmSheetMetrics.titleColor, ConfirmSheetMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(ConfirmSheetMetrics.messageColor, ConfirmSheetMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(ConfirmSheetMetrics.destructiveColor, ConfirmSheetMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(ConfirmSheetMetrics.cancelColor, ConfirmSheetMetrics.fill) >= 4.5)
    }

    @Test func eachRowOfTheStandInIsAtLeast44PointsTall() {
        #expect(ConfirmSheetMetrics.rowMinimumHeight >= 44)
        let height = HostedSize.size(of: face, width: 402).height
        #expect(height >= 2 * ConfirmSheetMetrics.rowMinimumHeight)
    }
}
