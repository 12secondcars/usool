import SwiftUI
import UsoolDesign

/// Sizes and colours shared by the live view and the snapshot face, so the two cannot drift apart.
enum EmptyStateMetrics {
    static var horizontalPadding: CGFloat { UsoolSpace.scale[8] }
    static var verticalPadding: CGFloat { UsoolSpace.scale[11] }
    static var spacing: CGFloat { UsoolSpace.scale[6] }
    static var actionSpacing: CGFloat { UsoolSpace.scale[8] }
    /// The glyph is 28 pt at the default size and grows with text, up to 40 pt; the tile is twice the glyph.
    static var glyphSize: CGFloat { 28 }
    static var glyphLimit: CGFloat { 40 }
    static let titleColor = UsoolColor.Text.primary
    static let messageColor = UsoolColor.Text.secondary
    static let iconColor = UsoolColor.Green.s700
    static let iconFill = UsoolColor.Surface.greenTint
}

/// The one layout. The live view puts a button in `action`; the face puts a fixed-state button there.
struct EmptyStateLayout<ActionView: View>: View {
    let systemImage: String
    let title: String
    let message: String
    @ViewBuilder let action: ActionView
    @ScaledMetric(relativeTo: .title) private var scaledGlyph = EmptyStateMetrics.glyphSize

    var body: some View {
        let glyph = min(scaledGlyph, EmptyStateMetrics.glyphLimit)
        VStack(spacing: EmptyStateMetrics.spacing) {
            Image(systemName: systemImage)
                .resizable()
                .scaledToFit()
                .frame(width: glyph, height: glyph)
                .foregroundStyle(EmptyStateMetrics.iconColor)
                .frame(width: glyph * 2, height: glyph * 2)
                .background(Circle().fill(EmptyStateMetrics.iconFill))
                .accessibilityHidden(EmptyState.iconIsDecorative)
            UsoolText(verbatim: title, style: .headline, color: EmptyStateMetrics.titleColor, alignment: .center)
                .accessibilityAddTraits(EmptyState.titleTraits)
            UsoolText(verbatim: message, style: .bodyS, color: EmptyStateMetrics.messageColor, alignment: .center)
            action
                .padding(.top, EmptyStateMetrics.actionSpacing)
        }
        .padding(.horizontal, EmptyStateMetrics.horizontalPadding)
        .padding(.vertical, EmptyStateMetrics.verticalPadding)
        .frame(maxWidth: .infinity)
    }
}

/// What a screen shows when there is nothing to list yet: a decorative icon, a title, a sentence of explanation and
/// at most one action. Copy comes from the caller (Content Spec 7.7); values in, a closure out.
public struct EmptyState: View {
    static let titleTraits: AccessibilityTraits = .isHeader
    static let iconIsDecorative = true

    private let systemImage: String
    private let title: LocalizedStringResource
    private let message: LocalizedStringResource
    private let action: StateAction?

    public init(
        systemImage: String,
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        action: StateAction? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.action = action
    }

    func triggerAction() { action?.trigger() }

    public var body: some View {
        EmptyStateLayout(
            systemImage: systemImage, title: String(localized: title), message: String(localized: message)
        ) {
            if let action {
                StateActionButton(action: action, variant: .primary, onTrigger: triggerAction)
            }
        }
    }
}

/// An empty state in a fixed pressed or disabled state (previews and snapshots).
struct EmptyStateFace: View {
    let systemImage: String
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let actionTitle: LocalizedStringResource?
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        EmptyStateLayout(
            systemImage: systemImage, title: String(localized: title), message: String(localized: message)
        ) {
            if let actionTitle {
                StateActionFace(title: actionTitle, variant: .primary, isPressed: isPressed, isEnabled: isEnabled)
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

#Preview("With an action") {
    EmptyState(
        systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
        message: Samples.resource(Samples.emptyNoLocationBody),
        action: StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {})
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("No action") {
    EmptyState(
        systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
        message: Samples.resource(Samples.emptyCircleNoPartnersBody)
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Action pressed") {
    EmptyStateFace(
        systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
        message: Samples.resource(Samples.emptyNoLocationBody),
        actionTitle: Samples.resource(Samples.emptyCircleNoLocationAction), isPressed: true, isEnabled: true
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Action disabled") {
    EmptyState(
        systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
        message: Samples.resource(Samples.emptyNoLocationBody),
        action: StateAction(
            title: Samples.resource(Samples.emptyCircleNoLocationAction), isEnabled: false, perform: {}
        )
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("With an action, AX3") {
    ScrollView {
        EmptyState(
            systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {})
        )
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("With an action, AX5") {
    ScrollView {
        EmptyState(
            systemImage: "location.slash", title: Samples.resource(Samples.emptyNoLocationTitle),
            message: Samples.resource(Samples.emptyNoLocationBody),
            action: StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {})
        )
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
