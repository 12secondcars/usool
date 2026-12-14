import SwiftUI
import UsoolDesign

/// Sizes and colours of the static stand-in that previews and snapshots draw for the confirmation.
enum ConfirmSheetMetrics {
    static var padding: CGFloat { UsoolSpace.scale[8] }
    static var spacing: CGFloat { UsoolSpace.scale[4] }
    static var rowMinimumHeight: CGFloat { 44 }
    static var borderWidth: CGFloat { 1 }
    static let fill = UsoolColor.Surface.card
    static let border = UsoolColor.Border.default
    static let titleColor = UsoolColor.Text.primary
    static let messageColor = UsoolColor.Text.secondary
    /// Destructive text is the wrong-answer orange (`Feedback.wrongBorder`), the one warm signal in the palette,
    /// and the row also says what it does in words, so colour is never the only signal.
    static let destructiveColor = UsoolColor.Feedback.wrongBorder
    static let cancelColor = UsoolColor.Text.primary
}

/// A confirmation before something that cannot be undone ("Reset all progress?"): a title, a message, one
/// destructive action and a cancel action. It is presented by the system's confirmation dialog, not drawn here:
///
/// - The system dialog gives the destructive role to VoiceOver and to the person (red, separated from the rest),
///   makes Cancel the default (a tap outside or the escape gesture runs it), and handles Dynamic Type to AX5,
///   Reduce Motion, Full Keyboard Access and Switch Control itself. Design 03 section 4.4 lets system sheets
///   keep their own presentation.
/// - A sheet drawn with tokens would need a destructive button style that `UsoolButton` does not have, and a third
///   button style beside `UsoolButton` and `StateAction` is what the kit avoids.
/// - The cost is that the dialog cannot be styled with tokens and `ImageRenderer` cannot draw it, so snapshots use
///   `ConfirmSheetFace`, a static stand-in with the same words. The real dialog is checked by what this type
///   builds it from (`actions()`, read in the tests) and by the UI tests that tap it (G3).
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

    /// The two buttons of the dialog. The destructive role is what makes the system treat the first as
    /// destructive; the cancel role makes the second the dialog's default way out.
    @ViewBuilder func actions() -> some View {
        Button(role: .destructive, action: confirm) { Text(verbatim: String(localized: destructiveTitle)) }
        Button(role: .cancel, action: cancel) { Text(verbatim: String(localized: cancelTitle)) }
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

/// What the confirmation says, drawn with plain views and tokens for previews and snapshots. It is not what
/// people see (the system draws that) and it is never shown in the app.
struct ConfirmSheetFace: View {
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let destructiveTitle: LocalizedStringResource
    let cancelTitle: LocalizedStringResource

    private func row(_ text: LocalizedStringResource, color: Color) -> some View {
        UsoolText(verbatim: String(localized: text), style: .body, weight: .bold, color: color, alignment: .center)
            .padding(.vertical, ConfirmSheetMetrics.spacing)
            .frame(maxWidth: .infinity, minHeight: ConfirmSheetMetrics.rowMinimumHeight)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        VStack(spacing: ConfirmSheetMetrics.spacing) {
            VStack(spacing: ConfirmSheetMetrics.spacing) {
                UsoolText(
                    verbatim: String(localized: title), style: .bodyS, weight: .bold,
                    color: ConfirmSheetMetrics.titleColor, alignment: .center
                )
                .accessibilityAddTraits(.isHeader)
                UsoolText(
                    verbatim: String(localized: message), style: .bodyS, color: ConfirmSheetMetrics.messageColor,
                    alignment: .center
                )
            }
            .padding(ConfirmSheetMetrics.padding)
            UsoolDivider()
            row(destructiveTitle, color: ConfirmSheetMetrics.destructiveColor)
            UsoolDivider()
            row(cancelTitle, color: ConfirmSheetMetrics.cancelColor)
        }
        .frame(maxWidth: .infinity)
        .background(shape.fill(ConfirmSheetMetrics.fill))
        .overlay(shape.strokeBorder(ConfirmSheetMetrics.border, lineWidth: ConfirmSheetMetrics.borderWidth))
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
        UsoolButton("Reset progress") { isPresented = true }
            .confirmSheet(isPresented: $isPresented, sampleSheet())
            .padding(20)
            .background(UsoolColor.Surface.canvas)
    }
}

#Preview("Reset progress, the system dialog") { ConfirmSheetPreview() }

#Preview("Reset progress, stand-in") {
    ConfirmSheetFace(
        title: Samples.resource(Samples.confirmResetTitle), message: Samples.resource(Samples.confirmResetMessage),
        destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
        cancelTitle: Samples.resource(Samples.confirmCancel)
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Stand-in, AX3") {
    ScrollView {
        ConfirmSheetFace(
            title: Samples.resource(Samples.confirmResetTitle),
            message: Samples.resource(Samples.confirmResetMessage),
            destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
            cancelTitle: Samples.resource(Samples.confirmCancel)
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Stand-in, AX5") {
    ScrollView {
        ConfirmSheetFace(
            title: Samples.resource(Samples.confirmResetTitle),
            message: Samples.resource(Samples.confirmResetMessage),
            destructiveTitle: Samples.resource(Samples.confirmResetDestructive),
            cancelTitle: Samples.resource(Samples.confirmCancel)
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
