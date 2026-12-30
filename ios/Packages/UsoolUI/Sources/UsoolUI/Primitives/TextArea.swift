import SwiftUI
import UsoolDesign

/// A short free-text field (the intention): an optional visible label, then a box that shows 3 to 5 lines and takes
/// at most 500 characters. The text and placeholder come from the caller and the text lives in the caller's binding;
/// the view stores nothing and never sends anything anywhere.
///
/// A visible label and the spoken name cannot differ (WCAG 2.5.3, Label in Name), so there are two initializers:
/// one with a visible label, which is also the accessibility label (the label itself is hidden from VoiceOver so the
/// question is read once, by the field), and one with an accessibility label only, for a screen that shows the
/// question elsewhere.
public struct TextArea: View {
    static var characterLimit: Int { 500 }

    private let label: String?
    private let accessibilityLabel: String
    private let placeholder: String
    private let isEnabled: Bool
    @Binding private var text: String
    @FocusState private var isFocused: Bool

    /// A field with a visible label, which VoiceOver also uses as the field's name.
    public init(label: String, placeholder: String, text: Binding<String>, isEnabled: Bool = true) {
        self.init(
            visibleLabel: label, accessibilityLabel: label, placeholder: placeholder, text: text, isEnabled: isEnabled
        )
    }

    /// A field with no visible label (the screen shows the question elsewhere); `accessibilityLabel` names it.
    public init(accessibilityLabel: String, placeholder: String, text: Binding<String>, isEnabled: Bool = true) {
        self.init(
            visibleLabel: nil, accessibilityLabel: accessibilityLabel, placeholder: placeholder, text: text,
            isEnabled: isEnabled
        )
    }

    private init(
        visibleLabel: String?, accessibilityLabel: String, placeholder: String, text: Binding<String>, isEnabled: Bool
    ) {
        self.label = visibleLabel
        self.accessibilityLabel = accessibilityLabel
        self.placeholder = placeholder
        self.isEnabled = isEnabled
        self._text = text
    }

    var visibleLabel: String? { label }
    var spokenLabel: String { accessibilityLabel }

    static func clamped(_ text: String) -> String {
        text.count > characterLimit ? String(text.prefix(characterLimit)) : text
    }

    /// Cuts the caller's text back to the limit (typing and pasting both pass through here).
    func limit() {
        let clamped = Self.clamped(text)
        if clamped != text { text = clamped }
    }

    public var body: some View {
        TextAreaLayout(label: label, isEnabled: isEnabled, isFocused: isFocused) {
            TextField(
                spokenLabel, text: $text,
                prompt: Text(verbatim: placeholder).foregroundStyle(TextAreaPalette.placeholder),
                axis: .vertical
            )
            .lineLimit(TextAreaMetrics.lineLimits)
            // A vertical field takes its description from the prompt; with no placeholder nothing names it.
            .accessibilityLabel(Text(verbatim: spokenLabel))
            .font(TextAreaMetrics.font)
            .foregroundStyle(TextAreaPalette.text(isEnabled: isEnabled))
            .disabled(!isEnabled)
            .textAreaBox()
            .focused($isFocused)
        }
        .onChange(of: text) { limit() }
    }
}

/// What the real field and the snapshot stand-in share, so they cannot drift apart.
enum TextAreaMetrics {
    static var lineLimits: ClosedRange<Int> { 3...5 }
    static var minimumHeight: CGFloat { 44 }
    static var padding: CGFloat { UsoolSpace.scale[6] }
    static var font: Font { UsoolFont.font(.bodyS) }
}

extension View {
    /// The padding and minimum height inside the bordered box.
    fileprivate func textAreaBox() -> some View {
        padding(TextAreaMetrics.padding)
            .frame(maxWidth: .infinity, minHeight: TextAreaMetrics.minimumHeight, alignment: .topLeading)
    }
}

enum TextAreaPalette {
    static let border = UsoolColor.Border.default
    static let placeholder = UsoolColor.Text.muted

    /// `Surface.card`, matching the option cards beside the field. On the Welcome canvas the prototype's #FBFBF8
    /// reads as a shade off its surface; white gives the same effect there.
    static func fill(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Surface.card : UsoolColor.Surface.muted
    }

    static func text(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Text.primary : UsoolColor.Text.muted
    }
}

/// The optional visible label above the bordered box, with the focus ring when the field has focus. The box sits
/// flush with the label and with full-width siblings; the ring is drawn outside the bounds.
private struct TextAreaLayout<Content: View>: View {
    let label: String?
    let isEnabled: Bool
    let isFocused: Bool
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            if let label {
                UsoolText(verbatim: label, style: .bodyS, weight: .bold)
                    .accessibilityHidden(true)
            }
            content
                .background(shape.fill(TextAreaPalette.fill(isEnabled: isEnabled)))
                .overlay(shape.strokeBorder(TextAreaPalette.border, lineWidth: 1))
                .usoolFocusRing(shape, isFocused: isFocused)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Draws what the field shows with plain text. A `TextField` is hosted by UIKit, which `ImageRenderer` cannot draw
/// (it paints a placeholder block), so snapshots use this stand-in. Font, padding and line limits come from
/// `TextAreaMetrics`, like the real field, and a test compares the two heights.
private struct TextAreaStaticField: View {
    let placeholder: String
    let text: String
    let isEnabled: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Reserves the minimum number of lines.
            Text(verbatim: String(repeating: "\n", count: TextAreaMetrics.lineLimits.lowerBound - 1))
                .font(TextAreaMetrics.font).hidden()
            Text(verbatim: text.isEmpty ? placeholder : text)
                .font(TextAreaMetrics.font)
                .foregroundStyle(
                    text.isEmpty ? TextAreaPalette.placeholder : TextAreaPalette.text(isEnabled: isEnabled)
                )
                .lineLimit(TextAreaMetrics.lineLimits.upperBound)
        }
        .textAreaBox()
    }
}

/// A field in a fixed state (previews and snapshots).
struct TextAreaFace: View {
    let label: String?
    let placeholder: String
    @Binding var text: String
    let isFocused: Bool
    let isEnabled: Bool

    var body: some View {
        TextAreaLayout(label: label, isEnabled: isEnabled, isFocused: isFocused) {
            TextAreaStaticField(placeholder: placeholder, text: text, isEnabled: isEnabled)
        }
    }
}

#if DEBUG
private struct TextAreaPreview: View {
    @State var text: String
    var isEnabled = true

    var body: some View {
        TextArea(
            label: "Why are you learning this?",
            placeholder: "In your own words. This stays on your phone.",
            text: $text, isEnabled: isEnabled
        )
        .padding(22)
        .background(UsoolColor.Surface.canvas)
    }
}

#Preview("Empty") { TextAreaPreview(text: "") }

#Preview("With text") {
    TextAreaPreview(text: "To pray with my family and understand what I am saying.")
}

#Preview("Longer than five lines") {
    TextAreaPreview(text: String(repeating: "I want to understand my faith step by step. ", count: 12))
}

#Preview("Disabled") { TextAreaPreview(text: "Not editable right now.", isEnabled: false) }

#Preview("No visible label") {
    TextArea(
        accessibilityLabel: "Why are you learning this?",
        placeholder: "In your own words. This stays on your phone.", text: .constant("")
    )
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView { TextAreaPreview(text: "To pray with my family.") }
        .dynamicTypeSize(.accessibility3)
}
#endif
