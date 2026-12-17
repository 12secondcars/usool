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

    /// The keyboard shortcuts the view carries, as values (not just that some modifier has the word in its name).
    private func shortcuts(_ view: some View) -> [KeyboardShortcut] {
        ViewProbe.values(of: KeyboardShortcut.self, in: view)
    }

    /// Return with no modifiers, which is what `.defaultAction` is (its localisation setting is not part of that).
    private func isDefaultAction(_ shortcut: KeyboardShortcut) -> Bool {
        shortcut.key == KeyboardShortcut.defaultAction.key
            && shortcut.modifiers == KeyboardShortcut.defaultAction.modifiers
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
        // The default action, and not some other shortcut: Return with no modifiers.
        #expect(Set(shortcuts(sheet().cancelButton()).map(isDefaultAction)) == [true])
        // Positive control: the same reader reports no shortcut on the destructive button, which has none.
        #expect(shortcuts(sheet().destructiveButton()).isEmpty)
        // And the two together carry exactly what the cancel button carries, so the shortcut sits on no other button.
        #expect(Set(shortcuts(sheet().actions()).map(isDefaultAction)) == [true])
        // The reader tells the default action from another shortcut.
        let other = Button {} label: { Text(verbatim: "x") }.keyboardShortcut("d", modifiers: .command)
        #expect(Set(shortcuts(other).map(isDefaultAction)) == [false])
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
