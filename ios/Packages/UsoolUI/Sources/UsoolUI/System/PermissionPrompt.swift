import SwiftUI
import UsoolDesign

enum PermissionPromptMetrics {
    /// Between the two stacked actions: more than the 8 pt minimum between neighbouring targets.
    static var actionSpacing: CGFloat { UsoolSpace.scale[6] }
}

/// The page layout is `EmptyState`'s (an icon tile, a headline, a sentence), with the two actions stacked under it.
struct PermissionPromptLayout<ActionsView: View>: View {
    let kind: PermissionPrompt.Kind
    let title: String
    let message: String
    @ViewBuilder let actions: ActionsView

    var body: some View {
        EmptyStateLayout(systemImage: kind.symbol, title: title, message: message) {
            VStack(spacing: PermissionPromptMetrics.actionSpacing) {
                actions
            }
        }
    }
}

/// The explanation shown before the system asks for a permission, so the person knows why before they see the
/// system's dialog (Onboarding plan, "Location permission, in context"). It has a continue action and a way out
/// ("Not now", or "Choose a city instead" for location), and nothing else.
///
/// It never asks for anything itself and imports no system framework beyond SwiftUI: the screen that shows it
/// requests the permission (from `UsoolPlatform`) when `continueAction` runs, and does whatever "not now" means
/// when `notNowAction` runs. It receives words and shows them; it keeps no record of the choice. Copy comes from the
/// caller (Content Spec 7.5).
public struct PermissionPrompt: View {
    /// What is being asked for. The compass is not here: it needs no permission on iOS (Content Spec 7.5).
    public enum Kind: CaseIterable, Sendable {
        case location, notifications, faceID

        var symbol: String {
            switch self {
            case .location: "location"
            case .notifications: "bell"
            case .faceID: "faceid"
            }
        }
    }

    static let continueVariant = UsoolButton.Variant.primary
    static let notNowVariant = UsoolButton.Variant.secondary

    private let kind: Kind
    private let title: LocalizedStringResource
    private let message: LocalizedStringResource
    private let continueAction: StateAction
    private let notNowAction: StateAction

    public init(
        kind: Kind,
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        continueAction: StateAction,
        notNowAction: StateAction
    ) {
        self.kind = kind
        self.title = title
        self.message = message
        self.continueAction = continueAction
        self.notNowAction = notNowAction
    }

    func triggerContinue() { continueAction.trigger() }
    func triggerNotNow() { notNowAction.trigger() }

    public var body: some View {
        PermissionPromptLayout(kind: kind, title: String(localized: title), message: String(localized: message)) {
            StateActionButton(action: continueAction, variant: Self.continueVariant, onTrigger: triggerContinue)
            StateActionButton(action: notNowAction, variant: Self.notNowVariant, onTrigger: triggerNotNow)
        }
    }
}

/// A prompt with its actions in a fixed pressed or disabled state (previews and snapshots).
struct PermissionPromptFace: View {
    let kind: PermissionPrompt.Kind
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let continueTitle: LocalizedStringResource
    let notNowTitle: LocalizedStringResource
    let isContinuePressed: Bool
    let isNotNowPressed: Bool
    let isEnabled: Bool

    var body: some View {
        PermissionPromptLayout(kind: kind, title: String(localized: title), message: String(localized: message)) {
            StateActionFace(
                title: continueTitle, variant: PermissionPrompt.continueVariant, isPressed: isContinuePressed,
                isEnabled: isEnabled
            )
            StateActionFace(
                title: notNowTitle, variant: PermissionPrompt.notNowVariant, isPressed: isNotNowPressed,
                isEnabled: isEnabled
            )
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func samplePrompt(
    _ kind: PermissionPrompt.Kind, title: String, message: String, allow: String, later: String,
    isEnabled: Bool = true
) -> PermissionPrompt {
    PermissionPrompt(
        kind: kind, title: Samples.resource(title), message: Samples.resource(message),
        continueAction: StateAction(title: Samples.resource(allow), isEnabled: isEnabled, perform: {}),
        notNowAction: StateAction(title: Samples.resource(later), isEnabled: isEnabled, perform: {})
    )
}

private var locationPrompt: PermissionPrompt {
    samplePrompt(
        .location, title: Samples.permissionsLocationTitle, message: Samples.permissionsLocationBody,
        allow: Samples.permissionsLocationAllow, later: Samples.permissionsLocationCity
    )
}

#Preview("Location") {
    locationPrompt.background(UsoolColor.Surface.canvas)
}

#Preview("Notifications") {
    samplePrompt(
        .notifications, title: Samples.permissionsNotificationsTitle, message: Samples.permissionsNotificationsBody,
        allow: Samples.permissionsNotificationsAllow, later: Samples.permissionsNotificationsLater
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Face ID") {
    samplePrompt(
        .faceID, title: Samples.permissionsNotesLocked, message: Samples.permissionsFaceIDFooter,
        allow: Samples.permissionsFaceIDLabel, later: Samples.permissionsNotificationsLater
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Continue pressed") {
    PermissionPromptFace(
        kind: .location, title: Samples.resource(Samples.permissionsLocationTitle),
        message: Samples.resource(Samples.permissionsLocationBody),
        continueTitle: Samples.resource(Samples.permissionsLocationAllow),
        notNowTitle: Samples.resource(Samples.permissionsLocationCity), isContinuePressed: true,
        isNotNowPressed: false, isEnabled: true
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Not now pressed") {
    PermissionPromptFace(
        kind: .notifications, title: Samples.resource(Samples.permissionsNotificationsTitle),
        message: Samples.resource(Samples.permissionsNotificationsBody),
        continueTitle: Samples.resource(Samples.permissionsNotificationsAllow),
        notNowTitle: Samples.resource(Samples.permissionsNotificationsLater), isContinuePressed: false,
        isNotNowPressed: true, isEnabled: true
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") {
    samplePrompt(
        .location, title: Samples.permissionsLocationTitle, message: Samples.permissionsLocationBody,
        allow: Samples.permissionsLocationAllow, later: Samples.permissionsLocationCity, isEnabled: false
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("Location, AX3") {
    ScrollView { locationPrompt }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Location, AX5") {
    ScrollView { locationPrompt }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
