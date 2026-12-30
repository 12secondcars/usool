import Accessibility
import SwiftUI
import UsoolDesign

/// One answer on a check-in question: the option's text, and after a choice the result. The state comes in as one
/// value and the tap goes out through a closure; the option scores nothing and remembers nothing (the check-in
/// reducer in UsoolDomain does that).
///
/// - `idle`: waiting for a choice (white, 1 pt border).
/// - `correct`: the right answer, once the question is answered (green tint, 2 pt green border, a tick).
/// - `wrong`: the user's choice when it was not right (red-orange tint and 2 pt border, a cross; red-orange is for
///   this and nothing else, 03 §1).
/// - `disabled`: any other option once the question is answered; it looks as it did and cannot be chosen.
///
/// A revealed option cannot be tapped again. Colour is never the only signal: the icon is drawn and VoiceOver says
/// the result in words ("Correct", "Not quite"). When the user's choice is revealed the option posts a VoiceOver
/// announcement (QA §4.4) with the text the caller gives it.
public struct AnswerOption: View {
    public enum State: Equatable, Hashable, CaseIterable, Sendable {
        case idle, correct, wrong, disabled
    }

    /// Frame: `min-height: 56px`.
    static var minimumHeight: CGFloat { 56 }
    /// Only an idle option can be chosen.
    static func isChoosable(_ state: State) -> Bool { state == .idle }

    private let text: String
    private let state: State
    private let announcement: String?
    private let action: () -> Void
    @Environment(\.isEnabled) private var environmentEnabled
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - text: the option, as the content pack gives it.
    ///   - state: where the option is now.
    ///   - announcement: what VoiceOver says when this option's result is revealed, for the option the user chose
    ///     (the screen passes it for that one only). `nil` or empty: nothing is announced.
    ///   - action: called when an idle option is tapped.
    public init(text: String, state: State, announcement: String? = nil, action: @escaping () -> Void) {
        self.text = text
        self.state = state
        self.announcement = announcement
        self.action = action
    }

    /// What the button calls. A revealed or disabled option never runs it, and neither does an option inside a
    /// disabled ancestor, so the rule holds wherever the option is hosted.
    func trigger(environmentEnabled: Bool) {
        guard Self.isChoosable(state), environmentEnabled else { return }
        action()
    }

    /// The announcement for a change of state: the caller's text, at high priority so a result is heard even if
    /// VoiceOver is mid-sentence (`AttributeScopes.AccessibilityAttributes.accessibilitySpeechAnnouncementPriority`),
    /// and only when an idle option becomes `correct` or `wrong`. Nothing for an option that is created revealed,
    /// goes back to idle, is revealed for a second time, or has no text.
    static func announcement(from old: State, to new: State, text: String?) -> AttributedString? {
        guard old == .idle, new == .correct || new == .wrong, let text, !text.isEmpty else { return nil }
        var spoken = AttributedString(text)
        spoken.accessibilitySpeechAnnouncementPriority = .high
        return spoken
    }

    /// Posts the announcement for a change of state through `post` (the VoiceOver notification in the view; a spy in
    /// a test).
    func announce(from old: State, to new: State, post: (AttributedString) -> Void) {
        guard let spoken = Self.announcement(from: old, to: new, text: announcement) else { return }
        post(spoken)
    }

    /// The result in words, for a revealed option; `nil` otherwise.
    static func spokenResult(_ state: State, locale: Locale, bundle: Bundle = .module) -> String? {
        switch state {
        case .correct:
            String(localized: "AnswerOption.correct", defaultValue: "Correct", bundle: bundle, locale: locale)
        case .wrong:
            String(localized: "AnswerOption.notQuite", defaultValue: "Not quite", bundle: bundle, locale: locale)
        case .idle, .disabled:
            nil
        }
    }

    /// An idle option is a button; a revealed one reports a result and offers no action.
    static func traits(_ state: State) -> AccessibilityTraits {
        switch state {
        case .idle, .disabled: .isButton
        case .correct, .wrong: .isStaticText
        }
    }

    public var body: some View {
        Button {
            trigger(environmentEnabled: environmentEnabled)
        } label: {
            AnswerOptionContent(text: text, state: state)
        }
        .buttonStyle(AnswerOptionStyle(state: state))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityValue(Self.spokenResult(state, locale: locale) ?? "")
        .accessibilityRemoveTraits(.isButton)
        .accessibilityAddTraits(Self.traits(state))
        .onChange(of: state) { old, new in
            announce(from: old, to: new) { AccessibilityNotification.Announcement($0).post() }
        }
        .disabled(state == .disabled)
    }
}

/// Colours and line widths for one state (frame: `Quiz.dc.html` option styles).
enum AnswerOptionPalette {
    static var text: Color { UsoolColor.Text.primary }

    static func fill(_ state: AnswerOption.State) -> Color {
        switch state {
        case .idle, .disabled: UsoolColor.Surface.card
        case .correct: UsoolColor.Surface.greenTint
        case .wrong: UsoolColor.Feedback.wrongFill
        }
    }

    static func border(_ state: AnswerOption.State) -> Color {
        switch state {
        case .idle, .disabled: UsoolColor.Border.default
        case .correct: UsoolColor.Brand.green
        case .wrong: UsoolColor.Feedback.wrongBorder
        }
    }

    static func borderWidth(_ state: AnswerOption.State) -> CGFloat {
        switch state {
        case .idle, .disabled: 1
        case .correct, .wrong: 2
        }
    }
}

private struct AnswerOptionIcon: View {
    let state: AnswerOption.State
    /// The frame's tick is 20 and its cross 18; both grow with the text.
    @ScaledMetric(relativeTo: .body) private var tick = UsoolSpace.scale[10]
    @ScaledMetric(relativeTo: .body) private var cross = UsoolSpace.scale[9]

    var body: some View {
        switch state {
        case .correct:
            Image(systemName: "checkmark")
                .font(UsoolFont.font(.body, weight: .bold))
                .foregroundStyle(UsoolColor.Brand.green)
                .frame(width: tick, height: tick)
                .accessibilityHidden(true)
        case .wrong:
            Image(systemName: "xmark")
                .font(UsoolFont.font(.body, weight: .bold))
                .foregroundStyle(UsoolColor.Feedback.wrongBorder)
                .frame(width: cross, height: cross)
                .accessibilityHidden(true)
        case .idle, .disabled:
            EmptyView()
        }
    }
}

private struct AnswerOptionContent: View {
    let text: String
    let state: AnswerOption.State
    @Environment(\.dynamicTypeSize) private var typeSize

    private var label: some View {
        UsoolText(verbatim: text, style: .body, weight: .semibold, color: AnswerOptionPalette.text)
    }

    /// One layout decision: the icon is at the end of the line, and at accessibility sizes it moves above the text
    /// so the words get the whole line (03 §8).
    var body: some View {
        if typeSize.isAccessibilitySize, state == .correct || state == .wrong {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                AnswerOptionIcon(state: state)
                label.frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            HStack(spacing: UsoolSpace.scale[5]) {
                label.frame(maxWidth: .infinity, alignment: .leading)
                AnswerOptionIcon(state: state)
            }
        }
    }
}

/// The rounded box around the content, in a given state and pressed or not.
struct AnswerOptionChrome<Label: View>: View {
    let state: AnswerOption.State
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        label
            .padding(.horizontal, UsoolSpace.scale[8])
            .padding(.vertical, UsoolSpace.scale[6])
            .frame(maxWidth: .infinity, minHeight: AnswerOption.minimumHeight, alignment: .leading)
            .background(shape.fill(AnswerOptionPalette.fill(state)))
            .overlay(
                shape.strokeBorder(
                    AnswerOptionPalette.border(state), lineWidth: AnswerOptionPalette.borderWidth(state)
                )
            )
            .contentShape(shape)
            .usoolFocusRing(shape)
            // One layer: faded child by child, a border over a fill would blend twice where they overlap.
            .compositingGroup()
            .opacity(AnswerOptionStyle.opacity(isPressed: isPressed, state: state, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct AnswerOptionStyle: ButtonStyle {
    let state: AnswerOption.State
    @Environment(\.isEnabled) private var environmentEnabled

    /// Pressed dims to 0.82 (03 §6), and only while the option can be chosen.
    static func opacity(isPressed: Bool, state: AnswerOption.State, isEnabled: Bool) -> Double {
        isEnabled && isPressed && AnswerOption.isChoosable(state) ? UsoolMotion.pressOpacity : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        AnswerOptionChrome(state: state, isPressed: configuration.isPressed, isEnabled: environmentEnabled) {
            configuration.label
        }
    }
}

/// An option face in a fixed state (previews and snapshots).
struct AnswerOptionFace: View {
    let text: String
    let state: AnswerOption.State
    let isPressed: Bool

    var body: some View {
        AnswerOptionChrome(state: state, isPressed: isPressed, isEnabled: true) {
            AnswerOptionContent(text: text, state: state)
        }
    }
}

#if DEBUG
/// Sample text is the first check-in's first question from the content pack (generated; see `QuizSample`).
private let sampleOptions = QuizSample.first[0].options

#Preview("Idle") {
    AnswerOption(text: sampleOptions[0], state: .idle, action: {})
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Idle, pressed") {
    AnswerOptionFace(text: sampleOptions[0], state: .idle, isPressed: true)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Correct") {
    AnswerOption(text: sampleOptions[2], state: .correct, announcement: QuizSample.announcement, action: {})
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Wrong") {
    AnswerOption(text: sampleOptions[1], state: .wrong, announcement: QuizSample.announcement, action: {})
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled after an answer") {
    AnswerOption(text: sampleOptions[0], state: .disabled, action: {})
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Longest real option, AX3") {
    let longest = QuizSample.longestOption.options[QuizSample.longestOptionIndex]
    VStack(spacing: UsoolSpace.scale[5]) {
        AnswerOption(text: longest, state: .idle, action: {})
        AnswerOption(text: longest, state: .wrong, action: {})
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Longest real option, AX5") {
    let longest = QuizSample.longestOption.options[QuizSample.longestOptionIndex]
    ScrollView {
        VStack(spacing: UsoolSpace.scale[5]) {
            AnswerOption(text: longest, state: .idle, action: {})
            AnswerOption(text: longest, state: .correct, action: {})
        }
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
