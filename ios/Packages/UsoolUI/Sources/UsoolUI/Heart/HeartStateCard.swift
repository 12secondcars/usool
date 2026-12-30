import SwiftUI
import UsoolDesign

/// One of the four states of the heart on the Heart screen: when it happens ("When you obey"), the response it asks
/// for, an explanation and a phrase to say (Arabic, transliteration and meaning). Every word is an input, from the
/// content; the view has no copy of its own, fetches nothing and stores nothing.
///
/// Selectable, as the screen's check-in "How is your heart right now?" needs (PRD 6.15): the header is a button and a
/// tap goes out through `onSelect`. `isSelected` is an input; the card keeps no selection of its own. Selecting a state
/// expands it, so a selected card shows the explanation and the phrase and a card that is not selected shows only the
/// when and the response. Saving the check-in is the screen's business, not the card's.
///
/// The phrase is the shared phrase panel in its compact variant (`ArabicPanel` with `.compact`): the green tint panel
/// of `Heart.dc.html` lines 35 to 37 with the Arabic beside the transliteration and the meaning, not a card inside this
/// card. From the accessibility text sizes the row stacks.
///
/// VoiceOver: the header is one button, "When you obey, Awareness of God's favor", with the selected trait when it is
/// selected (the state is not colour: the card also expands). Expanding adds the explanation, then the phrase in
/// reading order (Arabic in the Arabic voice, transliteration, meaning) as the next stops. Voice Control and Full
/// Keyboard Access say the response. The expanded and collapsed state has no spoken value of its own: there is no
/// approved wording for one. To be confirmed on a device (H-37).
public struct HeartStateCard: View {
    static var spacing: CGFloat { UsoolSpace.scale[4] }

    private let when: String
    private let response: String
    private let explanation: String
    private let arabic: String
    private let transliteration: String
    private let english: String
    private let isSelected: Bool
    private let showArabic: Bool
    private let onSelect: () -> Void
    @State private var isRevealed = false

    /// - Parameters:
    ///   - isSelected: whether the user has chosen this state; selected cards are expanded.
    ///   - showArabic: the user's "Show Arabic" setting; when off, a link reveals the Arabic in place.
    ///   - onSelect: called when the header is tapped.
    public init(
        when: String, response: String, explanation: String, arabic: String, transliteration: String,
        english: String, isSelected: Bool, showArabic: Bool = true, onSelect: @escaping () -> Void
    ) {
        self.when = when
        self.response = response
        self.explanation = explanation
        self.arabic = arabic
        self.transliteration = transliteration
        self.english = english
        self.isSelected = isSelected
        self.showArabic = showArabic
        self.onSelect = onSelect
    }

    var isExpanded: Bool { isSelected }

    func trigger() { onSelect() }

    private var isArabicVisible: Bool { showArabic || isRevealed }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Self.spacing) {
                Button {
                    trigger()
                } label: {
                    HeartStateHeaderContent(when: when, response: response)
                }
                .buttonStyle(HeartStateHeaderStyle())
                .accessibilityLabel(Text(verbatim: "\(when), \(response)"))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityInputLabels([response])
                if isExpanded {
                    UsoolText(verbatim: explanation, style: .bodyS, color: UsoolColor.Text.body, lineHeight: .declared)
                    ArabicPanel(
                        parts: ArabicPanel.parts(hasTransliteration: true, isArabicVisible: isArabicVisible),
                        arabic: arabic, transliteration: transliteration, english: english, arabicStyle: .s,
                        layout: .compact, onReveal: { isRevealed = true }
                    )
                }
            }
        }
    }
}

/// The header as it is drawn, without the button's pressed state: the when over the response, never under 44 pt.
struct HeartStateHeaderContent: View {
    static var minimumHeight: CGFloat { 44 }

    let when: String
    let response: String

    var body: some View {
        VStack(alignment: .leading, spacing: HeartStateCard.spacing) {
            UsoolText(verbatim: when, style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: response, style: .titleS)
        }
        .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, alignment: .leading)
        // A frame with only a minimum height can be given more than it needs by a stack that is short of room for its
        // siblings, and then it is not the height its text needs; this keeps the header at the height it asks for.
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
    }
}

/// The header's chrome for a state: pressed dims it to 0.82, and the focus ring is drawn around it.
struct HeartStateHeaderChrome<Content: View>: View {
    let isPressed: Bool
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
        content
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(isPressed ? UsoolMotion.pressOpacity : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

/// A `ButtonStyle`, so the label is the whole tappable area.
struct HeartStateHeaderStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HeartStateHeaderChrome(isPressed: configuration.isPressed) { configuration.label }
    }
}

#if DEBUG
@MainActor private func stateCard(
    _ state: PreviewHeartState, isSelected: Bool, showArabic: Bool = true
) -> HeartStateCard {
    HeartStateCard(
        when: state.when, response: state.response, explanation: state.explanation, arabic: state.arabic,
        transliteration: state.transliteration, english: state.english, isSelected: isSelected,
        showArabic: showArabic, onSelect: {}
    )
}

#Preview("Collapsed") {
    stateCard(PreviewSamples.firstState, isSelected: false)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Selected, expanded") {
    stateCard(PreviewSamples.firstState, isSelected: true)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Selected, Arabic hidden") {
    stateCard(PreviewSamples.secondState, isSelected: true, showArabic: false)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    Card {
        HeartStateHeaderChrome(isPressed: true) {
            HeartStateHeaderContent(
                when: PreviewSamples.firstState.when, response: PreviewSamples.firstState.response
            )
        }
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView { stateCard(PreviewSamples.secondState, isSelected: true).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { stateCard(PreviewSamples.firstState, isSelected: true).padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
