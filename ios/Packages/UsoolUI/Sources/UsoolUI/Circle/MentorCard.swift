import SwiftUI
import UsoolDesign

enum MentorCardMetrics {
    static var actionSpacing: CGFloat { UsoolSpace.scale[4] }
    static var textSpacing: CGFloat { UsoolSpace.scale[3] }
    /// The space inside each action pill, left and right of its title.
    static var buttonTextInset: CGFloat { StateActionMetrics.horizontalPadding }
    static let titleColor = UsoolColor.Text.onDark
    static let messageColor = UsoolColor.Text.onDarkMuted
}

/// The one layout. The live view puts real buttons in the action slots; the face puts fixed-state ones there.
struct MentorCardLayout<PrimaryView: View, SecondaryView: View>: View {
    let title: String
    let message: String
    @ViewBuilder let primary: PrimaryView
    @ViewBuilder let secondary: SecondaryView

    var body: some View {
        Card(.feature) {
            VStack(alignment: .leading, spacing: MentorCardMetrics.textSpacing) {
                UsoolText(verbatim: title, style: .headline, color: MentorCardMetrics.titleColor)
                    .accessibilityAddTraits(MentorCard.titleTraits)
                UsoolText(verbatim: message, style: .bodyS, color: MentorCardMetrics.messageColor)
            }
            VStack(spacing: MentorCardMetrics.actionSpacing) {
                primary
                secondary
            }
        }
    }
}

/// The mentor section of "Your circle" in the MVP (PRD 6.16): a card that says what a mentor is and points to the
/// next step. Which step is the caller's: with a partner set it is "Ask {partner} for a mentor" (their contact
/// link); without one, "See masjids near you". Every word comes from the caller, with no default, and each action is
/// a closure. The PRD defines no matched-mentor state for the MVP (name, "matched through", Message, Meet up), so
/// there is none here.
public struct MentorCard: View {
    static let titleTraits: AccessibilityTraits = .isHeader

    private let title: LocalizedStringResource
    private let message: LocalizedStringResource
    private let primary: StateAction
    private let secondary: StateAction?

    public init(
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        primary: StateAction,
        secondary: StateAction? = nil
    ) {
        self.title = title
        self.message = message
        self.primary = primary
        self.secondary = secondary
    }

    func triggerPrimary() { primary.trigger() }
    func triggerSecondary() { secondary?.trigger() }

    public var body: some View {
        MentorCardLayout(title: String(localized: title), message: String(localized: message)) {
            StateActionButton(action: primary, variant: .secondary, onTrigger: triggerPrimary)
        } secondary: {
            if let secondary {
                StateActionButton(action: secondary, variant: .secondary, onTrigger: triggerSecondary)
            }
        }
    }
}

/// The card with its first action in a fixed pressed or disabled state (previews and snapshots).
struct MentorCardFace: View {
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let primaryTitle: LocalizedStringResource
    let secondaryTitle: LocalizedStringResource?
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        MentorCardLayout(title: String(localized: title), message: String(localized: message)) {
            StateActionFace(title: primaryTitle, variant: .secondary, isPressed: isPressed, isEnabled: isEnabled)
        } secondary: {
            if let secondaryTitle {
                StateActionFace(title: secondaryTitle, variant: .secondary, isPressed: false, isEnabled: true)
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleCard(twoActions: Bool, isEnabled: Bool = true) -> MentorCard {
    MentorCard(
        title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
        primary: StateAction(title: Samples.resource(Samples.emptyMentorAction), isEnabled: isEnabled, perform: {}),
        secondary: twoActions
            ? StateAction(title: Samples.resource(Samples.emptyCircleNoLocationAction), perform: {}) : nil
    )
}

#Preview("One action") {
    sampleCard(twoActions: false).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Two actions") {
    sampleCard(twoActions: true).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Action pressed") {
    MentorCardFace(
        title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
        primaryTitle: Samples.resource(Samples.emptyMentorAction), secondaryTitle: nil, isPressed: true,
        isEnabled: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Action disabled") {
    sampleCard(twoActions: false, isEnabled: false).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Two actions, AX3") {
    ScrollView { sampleCard(twoActions: true).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Two actions, AX5") {
    ScrollView { sampleCard(twoActions: true).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
