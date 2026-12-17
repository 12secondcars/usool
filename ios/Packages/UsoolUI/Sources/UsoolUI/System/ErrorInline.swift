import SwiftUI
import UsoolDesign

/// Sizes and colours shared by the live view and the snapshot face, so the two cannot drift apart.
enum ErrorInlineMetrics {
    static var padding: CGFloat { UsoolSpace.scale[8] }
    static var spacing: CGFloat { UsoolSpace.scale[6] }
    static var textSpacing: CGFloat { UsoolSpace.scale[3] }
    /// The glyph is 20 pt at the default size and grows with text, up to 32 pt.
    static var glyphSize: CGFloat { 20 }
    static var glyphLimit: CGFloat { 32 }
    static var borderWidth: CGFloat { 1 }
    static let fill = UsoolColor.Feedback.wrongFill
    static let border = UsoolColor.Feedback.wrongBorder
    static let textColor = UsoolColor.Text.primary
    static let iconColor = UsoolColor.Feedback.wrongBorder
}

/// The one layout. The live view puts a button in `retry`; the face puts a fixed-state button there. The icon sits
/// beside the text, and above it from accessibility text sizes so the text keeps the full width.
struct ErrorInlineLayout<RetryView: View>: View {
    let title: String?
    let message: String
    @ViewBuilder let retry: RetryView
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var scaledGlyph = ErrorInlineMetrics.glyphSize

    private var icon: some View {
        let glyph = min(scaledGlyph, ErrorInlineMetrics.glyphLimit)
        return Image(systemName: "exclamationmark.circle.fill")
            .resizable()
            .scaledToFit()
            .frame(width: glyph, height: glyph)
            .foregroundStyle(ErrorInlineMetrics.iconColor)
            .accessibilityHidden(ErrorInline.iconIsDecorative)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: ErrorInlineMetrics.textSpacing) {
            if let title {
                UsoolText(verbatim: title, style: .bodyS, weight: .bold, color: ErrorInlineMetrics.textColor)
            }
            UsoolText(verbatim: message, style: .bodyS, color: ErrorInlineMetrics.textColor, lineHeight: .declared)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        VStack(alignment: .leading, spacing: ErrorInlineMetrics.spacing) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: ErrorInlineMetrics.spacing) {
                    icon
                    text
                }
            } else {
                HStack(alignment: .top, spacing: ErrorInlineMetrics.spacing) {
                    icon
                    text
                }
            }
            retry
        }
        .padding(ErrorInlineMetrics.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(ErrorInlineMetrics.fill))
        .overlay(shape.strokeBorder(ErrorInlineMetrics.border, lineWidth: ErrorInlineMetrics.borderWidth))
    }
}

/// A failure shown where it happened ("Couldn't load prayer times"): an icon, the message and a retry action. The
/// icon and the words both say something went wrong, so colour is never the only signal. Copy comes from the caller
/// (Content Spec 7.7); the action is optional (`error.timesOffline`, `compassNone` and `compassUnavailable` have none)
/// and is a closure: "Try again", or "Open Settings" for the compass message.
///
/// Not announced by the view: an inline error sits in the reading order of the screen that owns it. A screen that
/// shows one because a retry just failed announces that itself.
public struct ErrorInline: View {
    static let iconIsDecorative = true

    private let title: LocalizedStringResource?
    private let message: LocalizedStringResource
    private let retry: StateAction?

    public init(title: LocalizedStringResource?, message: LocalizedStringResource, retry: StateAction? = nil) {
        self.title = title
        self.message = message
        self.retry = retry
    }

    func triggerRetry() { retry?.trigger() }

    public var body: some View {
        ErrorInlineLayout(title: title.map { String(localized: $0) }, message: String(localized: message)) {
            if let retry {
                StateActionButton(action: retry, variant: .secondary, onTrigger: triggerRetry)
            }
        }
    }
}

/// An inline error with its retry in a fixed pressed or disabled state (previews and snapshots).
struct ErrorInlineFace: View {
    let title: LocalizedStringResource?
    let message: LocalizedStringResource
    let retryTitle: LocalizedStringResource?
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        ErrorInlineLayout(title: title.map { String(localized: $0) }, message: String(localized: message)) {
            if let retryTitle {
                UsoolButtonBody(resource: retryTitle, variant: .secondary, isPressed: isPressed, isEnabled: isEnabled)
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleRetry(isEnabled: Bool = true) -> StateAction {
    StateAction(title: Samples.resource(Samples.errorTimesFailedAction), isEnabled: isEnabled, perform: {})
}

#Preview("Title and message") {
    ErrorInline(
        title: Samples.resource(Samples.errorTimesFailedTitle),
        message: Samples.resource(Samples.errorTimesFailedBody), retry: sampleRetry()
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Message only") {
    ErrorInline(
        title: nil, message: Samples.resource(Samples.errorCompassMagneticBody),
        retry: StateAction(title: Samples.resource(Samples.errorCompassMagneticAction), perform: {})
    )
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Retry pressed") {
    ErrorInlineFace(
        title: Samples.resource(Samples.errorTimesFailedTitle),
        message: Samples.resource(Samples.errorTimesFailedBody),
        retryTitle: Samples.resource(Samples.errorTimesFailedAction), isPressed: true, isEnabled: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Retry disabled") {
    ErrorInline(
        title: Samples.resource(Samples.errorTimesFailedTitle),
        message: Samples.resource(Samples.errorTimesFailedBody), retry: sampleRetry(isEnabled: false)
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Title and message, AX3") {
    ScrollView {
        ErrorInline(
            title: Samples.resource(Samples.errorTimesFailedTitle),
            message: Samples.resource(Samples.errorTimesFailedBody), retry: sampleRetry()
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Title and message, AX5") {
    ScrollView {
        ErrorInline(
            title: Samples.resource(Samples.errorTimesFailedTitle),
            message: Samples.resource(Samples.errorTimesFailedBody), retry: sampleRetry()
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
