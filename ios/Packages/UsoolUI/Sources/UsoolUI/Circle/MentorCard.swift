import SwiftUI
import UsoolDesign

enum MentorCardMetrics {
    static var actionSpacing: CGFloat { UsoolSpace.scale[4] }
    static var textSpacing: CGFloat { UsoolSpace.scale[3] }
    static let actionVariant = UsoolButton.Variant.secondary
    static let titleColor = UsoolColor.Text.onDark
    static let messageColor = UsoolColor.Text.onDarkMuted
}

/// The action's pill, full width like the frame's buttons (`flex: 1`, `Circle.dc.html`). Fill, border, height, focus
/// ring and the 0.82 pressed opacity come from `UsoolButton.Variant.secondary` and `UsoolButtonStyle`. From
/// accessibility text sizes the pill becomes a rounded rectangle so a wrapped title does not turn it into a blob.
struct MentorCardActionChrome<Label: View>: View {
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let variant = MentorCardMetrics.actionVariant
        let shape = RoundedRectangle(
            cornerRadius: dynamicTypeSize.isAccessibilitySize ? UsoolRadius.xl : variant.height / 2,
            style: .continuous
        )
        label
            .padding(.horizontal, StateActionMetrics.horizontalPadding)
            .padding(.vertical, UsoolSpace.scale[6])
            .frame(maxWidth: .infinity, minHeight: variant.height)
            .background {
                if let fill = variant.fill(isEnabled: isEnabled) { shape.fill(fill) }
            }
            .overlay {
                if let border = variant.border { shape.strokeBorder(border, lineWidth: 1) }
            }
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(UsoolButtonStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct MentorCardActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        MentorCardActionChrome(isPressed: configuration.isPressed, isEnabled: isEnabled) { configuration.label }
    }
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
                UsoolText(verbatim: message, style: .captionS, color: MentorCardMetrics.messageColor)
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
            Button(action: trigger) {
                StateActionLabel(title: action.title, variant: MentorCardMetrics.actionVariant)
            }
            .buttonStyle(MentorCardActionStyle())
            .disabled(!action.isEnabled)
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
            MentorCardActionChrome(isPressed: isPressed, isEnabled: isEnabled) {
                StateActionLabel(
                    title: actionTitle, variant: MentorCardMetrics.actionVariant, isEnabled: isEnabled
                )
            }
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleCard(isEnabled: Bool = true) -> MentorCard {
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
