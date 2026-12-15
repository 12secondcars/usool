import SwiftUI
import UsoolDesign

/// A confirmation before something that cannot be undone ("Reset all progress?"): a title, a message, one
/// destructive action and a cancel action. It is presented by the system's confirmation dialog, not drawn here:
///
/// - The system dialog gives the destructive role to VoiceOver and to the person (red, separated from the rest),
///   makes the cancel button the dialog's way out, and handles Dynamic Type to AX5, Reduce Motion, Full Keyboard
///   Access and Switch Control itself. Design 03 section 4.4 lets system sheets keep their own presentation.
/// - Cancel is also the default action. Apple's documentation for `confirmationDialog` says "The default button will
///   be shown with greater prominence. You can influence the default button by assigning it the `defaultAction`
///   keyboard shortcut", and `defaultAction` is "the Return (↩) key and no modifiers". For a reset the safe choice
///   is the prominent one, so Cancel carries it and the destructive button does not.
/// - A sheet drawn with tokens would need a destructive button style that `UsoolButton` does not have, and a third
///   button style beside `UsoolButton` and `StateAction` is what the kit avoids. The same documentation says that on
///   iOS the dialog supports only buttons whose labels are `Text`, so the labels here are plain `Text`.
/// - The cost is that the dialog cannot be styled with tokens and the snapshot renderer cannot draw it, so there is
///   no snapshot of it. A G3 UI test taps the real dialog, screenshots it and runs the accessibility audit on it;
///   until then the tests read what this type builds the dialog from (`actions()`).
///
/// All copy and both closures come from the caller (Content Spec 7.9). Nothing here performs the reset.
public struct ConfirmSheet {
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let destructiveTitle: LocalizedStringResource
    let cancelTitle: LocalizedStringResource
    let onConfirm: () -> Void
    let onCancel: () -> Void

    public init(
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        destructiveTitle: LocalizedStringResource,
        cancelTitle: LocalizedStringResource,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.destructiveTitle = destructiveTitle
        self.cancelTitle = cancelTitle
        self.onConfirm = onConfirm
        self.onCancel = onCancel
    }

    func confirm() { onConfirm() }
    func cancel() { onCancel() }

    /// The destructive button. Its role is what makes the system treat it as destructive.
    @ViewBuilder func destructiveButton() -> some View {
        Button(role: .destructive, action: confirm) { Text(verbatim: String(localized: destructiveTitle)) }
    }

    /// The cancel button: the cancel role makes it the dialog's way out, and the default-action shortcut makes it the
    /// prominent button.
    @ViewBuilder func cancelButton() -> some View {
        Button(role: .cancel, action: cancel) { Text(verbatim: String(localized: cancelTitle)) }
            .keyboardShortcut(.defaultAction)
    }

    /// The two buttons of the dialog.
    @ViewBuilder func actions() -> some View {
        destructiveButton()
        cancelButton()
    }
}

extension View {
    /// Shows `sheet` as a confirmation dialog while `isPresented` is true.
    public func confirmSheet(isPresented: Binding<Bool>, _ sheet: ConfirmSheet) -> some View {
        confirmationDialog(
            Text(verbatim: String(localized: sheet.title)), isPresented: isPresented, titleVisibility: .visible,
            actions: { sheet.actions() }, message: { Text(verbatim: String(localized: sheet.message)) }
        )
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleSheet() -> ConfirmSheet {
    ConfirmSheet(
        title: Samples.resource(Samples.confirmResetTitle), message: Samples.resource(Samples.confirmResetMessage),
        destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
        cancelTitle: Samples.resource(Samples.confirmCancel), onConfirm: {}, onCancel: {}
    )
}

private struct ConfirmSheetPreview: View {
    @State var isPresented = true

    var body: some View {
        UsoolButton(LocalizedStringKey(Samples.settingsResetProgress)) { isPresented = true }
            .confirmSheet(isPresented: $isPresented, sampleSheet())
            .padding(20)
            .background(UsoolColor.Surface.canvas)
    }
}

#Preview("Reset progress, the system dialog") { ConfirmSheetPreview() }
#endif
