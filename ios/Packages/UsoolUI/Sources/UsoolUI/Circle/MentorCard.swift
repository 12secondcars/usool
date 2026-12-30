import SwiftUI
import UsoolDesign

enum MentorCardMetrics {
    static var actionSpacing: CGFloat { UsoolSpace.scale[4] }
    static var textSpacing: CGFloat { UsoolSpace.scale[3] }
    /// The frame's "Message" pill: white, green label, no line, filling the row (`Circle.dc.html`, `flex: 1`).
    static let actionVariant = UsoolButton.Variant.secondary
    static let actionWidth = UsoolButton.Width.fill
    static let actionDrawsBorder = false
    static let titleColor = UsoolColor.Text.onDark
    static let messageColor = UsoolColor.Text.onDarkMuted
}

/// The one layout. The live view puts a real button in `action`; the face puts a fixed-state one there.
struct MentorCardLayout<ActionView: View>: View {
    let title: String
    let message: String
    @ViewBuilder let action: ActionView

    var body: some View {
        Card(.feature) {
            VStack(alignment: .leading, spacing: MentorCardMetrics.textSpacing) {
                UsoolText(verbatim: title, style: .headline, color: MentorCardMetrics.titleColor)
                    .accessibilityAddTraits(MentorCard.titleTraits)
                // The frame's in-card secondary text is 12.5 px (`Circle.dc.html`): `captionS`.
                UsoolText(
                    verbatim: message, style: .captionS, color: MentorCardMetrics.messageColor, lineHeight: .declared
                )
            }
            action
        }
    }
}

/// The mentor section of "Your circle" in the MVP (PRD 6.16): a card that says what a mentor is and points to the
/// next step. The next step is one action, and which one is the caller's: with a partner set it is "Ask {partner}
/// for a mentor" (their contact link); without one, "See masjids near you". They are alternatives, so the card takes
/// one. Every word comes from the caller, with no default, and the action is a closure. The PRD defines no
/// matched-mentor state for the MVP (name, "matched through", Message, Meet up), so there is none here.
public struct MentorCard: View {
    static let titleTraits: AccessibilityTraits = .isHeader

    private let title: LocalizedStringResource
    private let message: LocalizedStringResource
    private let action: StateAction

    public init(title: LocalizedStringResource, message: LocalizedStringResource, action: StateAction) {
        self.title = title
        self.message = message
        self.action = action
    }

    func trigger() { action.trigger() }

    public var body: some View {
        MentorCardLayout(title: String(localized: title), message: String(localized: message)) {
            StateActionButton(
                action: action, variant: MentorCardMetrics.actionVariant, width: MentorCardMetrics.actionWidth,
                drawsBorder: MentorCardMetrics.actionDrawsBorder, onTrigger: trigger
            )
        }
    }
}

/// The card with its action in a fixed pressed or disabled state (previews and snapshots).
struct MentorCardFace: View {
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let actionTitle: LocalizedStringResource
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        MentorCardLayout(title: String(localized: title), message: String(localized: message)) {
            UsoolButtonBody(
                text: .resource(actionTitle), variant: MentorCardMetrics.actionVariant,
                width: MentorCardMetrics.actionWidth, drawsBorder: MentorCardMetrics.actionDrawsBorder,
                isPressed: isPressed, isEnabled: isEnabled
            )
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

@MainActor private func sampleCard(isEnabled: Bool = true) -> MentorCard {
    MentorCard(
        title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
        action: StateAction(title: Samples.resource(Samples.emptyMentorAction), isEnabled: isEnabled, perform: {})
    )
}

#Preview("Action") {
    sampleCard().padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Action pressed") {
    MentorCardFace(
        title: Samples.resource(Samples.emptyMentorTitle), message: Samples.resource(Samples.emptyMentorBody),
        actionTitle: Samples.resource(Samples.emptyMentorAction), isPressed: true, isEnabled: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Action disabled") {
    sampleCard(isEnabled: false).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Action, AX3") {
    ScrollView { sampleCard().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Action, AX5") {
    ScrollView { sampleCard().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
