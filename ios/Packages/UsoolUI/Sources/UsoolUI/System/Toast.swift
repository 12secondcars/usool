import SwiftUI
import UsoolDesign

/// Sizes and colours shared by the live view and the snapshot face, so the two cannot drift apart.
enum ToastMetrics {
    static var padding: CGFloat { UsoolSpace.scale[8] }
    static var spacing: CGFloat { UsoolSpace.scale[6] }
    static var borderWidth: CGFloat { 1 }
    /// The glyph is 20 pt at the default size and grows with text, up to 32 pt.
    static var glyphSize: CGFloat { 20 }
    static var glyphLimit: CGFloat { 32 }
    static let fill = UsoolColor.Surface.card
    static let border = UsoolColor.Border.default
    static let textColor = UsoolColor.Text.primary
}

/// The one layout. The live view puts a button in `action`; the face puts a fixed-state button there. The icon,
/// the message and the action sit in one row, and in a column from accessibility text sizes so the message keeps
/// the full width.
struct ToastLayout<ActionView: View>: View {
    let variant: Toast.Variant
    let message: String
    @ViewBuilder let action: ActionView
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var scaledGlyph = ToastMetrics.glyphSize

    private var icon: some View {
        let glyph = min(scaledGlyph, ToastMetrics.glyphLimit)
        return Image(systemName: variant.symbol)
            .resizable()
            .scaledToFit()
            .frame(width: glyph, height: glyph)
            .foregroundStyle(variant.iconColor)
            .accessibilityHidden(Toast.iconIsDecorative)
    }

    private var text: some View {
        UsoolText(verbatim: message, style: .bodyS, color: ToastMetrics.textColor, lineHeight: .declared)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: ToastMetrics.spacing) {
                    icon
                    text
                    action
                }
            } else {
                HStack(alignment: .center, spacing: ToastMetrics.spacing) {
                    icon
                    text
                    action
                }
            }
        }
        .padding(ToastMetrics.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(ToastMetrics.fill))
        .overlay(shape.strokeBorder(ToastMetrics.border, lineWidth: ToastMetrics.borderWidth))
    }
}

/// A short message that confirms something ("Marked Zuhr as prayed.") or informs ("Zuhr starts at 1:15 PM."), with
/// at most one action (Undo). It is announced to VoiceOver when it appears. The icon and the words both say which
/// kind it is, so colour is never the only signal.
///
/// How long it stays is the screen's: the screen shows it, waits `Toast.undoLifetime` (five seconds for an Undo,
/// PRD 6.3: "Undo snackbar for 5 s"), and removes it, animating with `Toast.animation(reduceMotion:)`. The view holds
/// no timer and no state; it reports the action and the dismissal through closures. It announces its message when it
/// appears and again if the message changes. Copy comes from the caller (Content Spec 7.4).
public struct Toast: View {
    public enum Variant: CaseIterable, Sendable {
        case success, info

        var symbol: String {
            switch self {
            case .success: "checkmark.circle"
            case .info: "info.circle"
            }
        }

        var iconColor: Color {
            switch self {
            case .success: UsoolColor.Green.s700
            case .info: UsoolColor.Brand.blue
            }
        }
    }

    /// How a toast enters and leaves.
    enum Entrance: Equatable {
        /// Reduce Motion: it appears and leaves where it is, with no movement and no fade.
        case none
        /// It rises from the bottom edge while it fades in, and leaves the same way.
        case slideAndFade

        var transition: AnyTransition {
            switch self {
            case .none: .identity
            case .slideAndFade: .move(edge: .bottom).combined(with: .opacity)
            }
        }
    }

    /// How long an Undo toast stays on screen (PRD 6.3: "Undo snackbar for 5 s"). The screen waits this long; the
    /// view does not.
    public static let undoLifetime: Duration = .seconds(5)

    static let iconIsDecorative = true
    static let actionVariant = UsoolButton.Variant.ghost

    static func entrance(reduceMotion: Bool) -> Entrance {
        reduceMotion ? .none : .slideAndFade
    }

    /// The animation for showing and removing the toast, or nil with Reduce Motion so it changes instantly. The
    /// screen passes it to `withAnimation`.
    public static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: UsoolMotion.base)
    }

    private let variant: Variant
    private let message: LocalizedStringResource
    private let action: StateAction?
    private let onDismiss: () -> Void
    private let announce: (String) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - action: the one optional action ("Undo"). It runs, then `onDismiss` runs.
    ///   - onDismiss: called when the action has run; the screen also calls it itself when the lifetime ends.
    public init(
        variant: Variant,
        message: LocalizedStringResource,
        action: StateAction? = nil,
        onDismiss: @escaping () -> Void
    ) {
        self.init(
            variant: variant, message: message, action: action, onDismiss: onDismiss,
            announce: { AccessibilityNotification.Announcement($0).post() }
        )
    }

    init(
        variant: Variant,
        message: LocalizedStringResource,
        action: StateAction?,
        onDismiss: @escaping () -> Void,
        announce: @escaping (String) -> Void
    ) {
        self.variant = variant
        self.message = message
        self.action = action
        self.onDismiss = onDismiss
        self.announce = announce
    }

    func triggerAction() {
        guard let action, action.isEnabled else { return }
        action.trigger()
        onDismiss()
    }

    /// The toast with the entrance chosen for the Reduce Motion setting; `body` passes the real setting.
    func content(reduceMotion: Bool) -> some View {
        let text = String(localized: message)
        return ToastLayout(variant: variant, message: text) {
            if let action {
                StateActionButton(action: action, variant: Self.actionVariant, onTrigger: triggerAction)
            }
        }
        .transition(Self.entrance(reduceMotion: reduceMotion).transition)
        .onAppear { announce(text) }
        .onChange(of: text) { _, newText in announce(newText) }
    }

    public var body: some View {
        content(reduceMotion: reduceMotion)
    }
}

/// A toast with its action in a fixed pressed or disabled state (previews and snapshots).
struct ToastFace: View {
    let variant: Toast.Variant
    let message: LocalizedStringResource
    let actionTitle: LocalizedStringResource?
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        ToastLayout(variant: variant, message: String(localized: message)) {
            if let actionTitle {
                UsoolButtonBody(
                    resource: actionTitle, variant: Toast.actionVariant, isPressed: isPressed, isEnabled: isEnabled
                )
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleUndo(isEnabled: Bool = true) -> StateAction {
    StateAction(title: Samples.resource(Samples.toastUndoAction), isEnabled: isEnabled, perform: {})
}

#Preview("Success with Undo") {
    Toast(
        variant: .success, message: Samples.resource(Samples.toastSuccessMessage), action: sampleUndo(),
        onDismiss: {}
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Success") {
    Toast(variant: .success, message: Samples.resource(Samples.toastSuccessMessage), onDismiss: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Info") {
    Toast(variant: .info, message: Samples.resource(Samples.toastInfoMessage), onDismiss: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Undo pressed") {
    ToastFace(
        variant: .success, message: Samples.resource(Samples.toastSuccessMessage),
        actionTitle: Samples.resource(Samples.toastUndoAction), isPressed: true, isEnabled: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Undo disabled") {
    Toast(
        variant: .success, message: Samples.resource(Samples.toastSuccessMessage),
        action: sampleUndo(isEnabled: false), onDismiss: {}
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Success with Undo, AX3") {
    ScrollView {
        Toast(
            variant: .success, message: Samples.resource(Samples.toastSuccessMessage), action: sampleUndo(),
            onDismiss: {}
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Success with Undo, AX5") {
    ScrollView {
        Toast(
            variant: .success, message: Samples.resource(Samples.toastSuccessMessage), action: sampleUndo(),
            onDismiss: {}
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
