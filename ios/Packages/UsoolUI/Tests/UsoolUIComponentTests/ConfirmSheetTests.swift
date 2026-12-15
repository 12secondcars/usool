import SwiftUI
import Testing
@testable import UsoolUI

/// The system confirmation dialog cannot be styled with tokens or drawn by the snapshot renderer, so it has no
/// snapshot. A G3 UI test taps the real dialog, screenshots it and runs the accessibility audit on it. These tests
/// read what this type builds the dialog from.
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

    private func shortcuts(_ probe: ViewProbe) -> [String] {
        probe.modifierDescriptions.filter { $0.contains("KeyboardShortcut") }
    }

    // What the real dialog is built from

    @Test func theDestructiveActionHasTheDestructiveRoleAndTheCancelActionTheCancelRole() {
        let probe = ViewProbe(sheet().actions())
        #expect(probe.buttons.count == 2)
        #expect(probe.button(titled: Samples.confirmResetDestructive)?.role == .destructive)
        #expect(probe.button(titled: Samples.confirmCancel)?.role == .cancel)
        #expect(probe.buttons.allSatisfy { !$0.isDisabled })
    }

    @Test func cancelIsTheDefaultActionAndTheDestructiveButtonIsNot() {
        let cancel = ViewProbe(sheet().cancelButton())
        #expect(!shortcuts(cancel).isEmpty, "\(cancel.modifierDescriptions)")
        // Positive control: the same probe reports no shortcut on the destructive button, which has none.
        #expect(shortcuts(ViewProbe(sheet().destructiveButton())).isEmpty)
        // And the two together carry exactly what the cancel button carries, so the shortcut sits on no other button.
        #expect(shortcuts(ViewProbe(sheet().actions())).count == shortcuts(cancel).count)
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
}
