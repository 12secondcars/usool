import SwiftUI
import UsoolDesign

/// Sizes and colours shared by the live view and the snapshot face, so the two cannot drift apart.
enum EmptyStateMetrics {
    static var horizontalPadding: CGFloat { UsoolSpace.scale[8] }
    static var verticalPadding: CGFloat { UsoolSpace.scale[11] }
    static var spacing: CGFloat { UsoolSpace.scale[6] }
    static var actionSpacing: CGFloat { UsoolSpace.scale[8] }
    /// The space between the primary and the secondary action.
    static var buttonSpacing: CGFloat { UsoolSpace.scale[4] }
    /// The glyph is 28 pt at the default size and grows with text, up to 40 pt; the tile is twice the glyph.
    static var glyphSize: CGFloat { 28 }
    static var glyphLimit: CGFloat { 40 }
    static let titleColor = UsoolColor.Text.primary
    static let messageColor = UsoolColor.Text.secondary
    static let iconColor = UsoolColor.Green.s700
    static let iconFill = UsoolColor.Surface.greenTint
}

/// The one layout. The live view puts buttons in `actions`; the face puts fixed-state ones there.
struct EmptyStateLayout<ActionsView: View>: View {
    let systemImage: String
    let title: String
    let message: String
    @ViewBuilder let actions: ActionsView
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
            UsoolText(
                verbatim: message, style: .bodyS, color: EmptyStateMetrics.messageColor, alignment: .center,
                lineHeight: .declared
            )
            actions
                .padding(.top, EmptyStateMetrics.actionSpacing)
        }
        .padding(.horizontal, EmptyStateMetrics.horizontalPadding)
        .padding(.vertical, EmptyStateMetrics.verticalPadding)
        .frame(maxWidth: .infinity)
    }
}

/// What a screen shows when there is nothing to list yet: a decorative icon, a title, a sentence of explanation and
/// up to two actions (Content Spec 7.7 gives `empty.noLocation` "Use my location" and "Choose a city"). The first is
/// the primary button; the second, when there is one, is a secondary button below it. Copy comes from the caller;
/// values in, closures out.
public struct EmptyState: View {
    static let titleTraits: AccessibilityTraits = .isHeader
    static let iconIsDecorative = true

    private let systemImage: String
    private let title: LocalizedStringResource
    private let message: LocalizedStringResource
    private let action: StateAction?
    private let secondaryAction: StateAction?

    public init(
        systemImage: String,
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        action: StateAction? = nil,
        secondaryAction: StateAction? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.action = action
        self.secondaryAction = secondaryAction
    }

    func triggerAction() { action?.trigger() }

    func triggerSecondaryAction() { secondaryAction?.trigger() }

    public var body: some View {
        EmptyStateLayout(
            systemImage: systemImage, title: String(localized: title), message: String(localized: message)
        ) {
            if action != nil || secondaryAction != nil {
                VStack(spacing: EmptyStateMetrics.buttonSpacing) {
                    if let action {
                        StateActionButton(action: action, variant: .primary, onTrigger: triggerAction)
                    }
                    if let secondaryAction {
                        StateActionButton(
                            action: secondaryAction, variant: .secondary, onTrigger: triggerSecondaryAction
                        )
                    }
                }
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
    var secondaryTitle: LocalizedStringResource?
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        EmptyStateLayout(
            systemImage: systemImage, title: String(localized: title), message: String(localized: message)
        ) {
            if actionTitle != nil || secondaryTitle != nil {
                VStack(spacing: EmptyStateMetrics.buttonSpacing) {
                    if let actionTitle {
                        UsoolButtonBody(
                            resource: actionTitle, variant: .primary, isPressed: isPressed, isEnabled: isEnabled
                        )
                    }
                    if let secondaryTitle {
                        UsoolButtonBody(
                            resource: secondaryTitle, variant: .secondary, isPressed: false, isEnabled: isEnabled
                        )
                    }
                }
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

@MainActor private func noLocation(
    primaryEnabled: Bool = true, secondaryEnabled: Bool = true, twoActions: Bool = true
) -> EmptyState {
    EmptyState(
        systemImage: "location", title: Samples.resource(Samples.emptyNoLocationTitle),
        message: Samples.resource(Samples.emptyNoLocationBody),
        action: StateAction(
            title: Samples.resource(Samples.emptyNoLocationPrimaryAction), isEnabled: primaryEnabled, perform: {}
        ),
        secondaryAction: twoActions
            ? StateAction(
                title: Samples.resource(Samples.emptyNoLocationSecondaryAction), isEnabled: secondaryEnabled,
                perform: {}
            ) : nil
    )
}

#Preview("Two actions") {
    noLocation().background(UsoolColor.Surface.canvas)
}

#Preview("One action") {
    noLocation(twoActions: false).background(UsoolColor.Surface.canvas)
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
        systemImage: "location", title: Samples.resource(Samples.emptyNoLocationTitle),
        message: Samples.resource(Samples.emptyNoLocationBody),
        actionTitle: Samples.resource(Samples.emptyNoLocationPrimaryAction),
        secondaryTitle: Samples.resource(Samples.emptyNoLocationSecondaryAction), isPressed: true, isEnabled: true
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Actions disabled") {
    noLocation(primaryEnabled: false, secondaryEnabled: false).background(UsoolColor.Surface.canvas)
}

#Preview("Two actions, AX3") {
    ScrollView { noLocation() }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Two actions, AX5") {
    ScrollView { noLocation() }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
