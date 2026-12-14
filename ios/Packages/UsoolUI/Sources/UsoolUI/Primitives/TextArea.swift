import SwiftUI
import UsoolDesign

/// A short free-text field (the intention): a label, then a box that shows 3 to 5 lines and takes at most 500
/// characters. The label and placeholder come from the caller and the text lives in the caller's binding; the view
/// stores nothing and never sends anything anywhere.
public struct TextArea: View {
    static var characterLimit: Int { 500 }
    static var lineLimits: ClosedRange<Int> { 3...5 }
    static var minimumHeight: CGFloat { 44 }

    private let label: String
    private let placeholder: String
    private let isEnabled: Bool
    @Binding private var text: String
    @FocusState private var isFocused: Bool

    public init(label: String, placeholder: String, text: Binding<String>, isEnabled: Bool = true) {
        self.label = label
        self.placeholder = placeholder
        self.isEnabled = isEnabled
        self._text = text
    }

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
            TextAreaField(label: label, placeholder: placeholder, text: $text, isEnabled: isEnabled)
                .focused($isFocused)
        }
        .onChange(of: text) { limit() }
    }
}

enum TextAreaPalette {
    static let border = UsoolColor.Border.default
    static let placeholder = UsoolColor.Text.muted

    static func fill(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Surface.card : UsoolColor.Surface.muted
    }

    static func text(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Text.primary : UsoolColor.Text.muted
    }
}

private struct TextAreaField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let isEnabled: Bool

    var body: some View {
        TextField(
            label, text: $text,
            prompt: Text(verbatim: placeholder).foregroundStyle(TextAreaPalette.placeholder),
            axis: .vertical
        )
        .lineLimit(TextArea.lineLimits)
        .font(UsoolFont.font(.bodyS))
        .foregroundStyle(TextAreaPalette.text(isEnabled: isEnabled))
        .disabled(!isEnabled)
        .padding(UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, minHeight: TextArea.minimumHeight, alignment: .topLeading)
    }
}

/// The visible label above the bordered box, with the focus ring when the field has focus.
private struct TextAreaLayout<Content: View>: View {
    let label: String
    let isEnabled: Bool
    let isFocused: Bool
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: label, style: .body, weight: .bold)
            content
                .background(shape.fill(TextAreaPalette.fill(isEnabled: isEnabled)))
                .overlay(shape.strokeBorder(TextAreaPalette.border, lineWidth: 1))
                .overlay {
                    if isFocused {
                        shape
                            .stroke(UsoolColor.Ring.focus, lineWidth: FocusRing<RoundedRectangle>.lineWidth)
                            .padding(-(FocusRing<RoundedRectangle>.offset + FocusRing<RoundedRectangle>.lineWidth / 2))
                            .accessibilityHidden(true)
                    }
                }
                .padding(FocusRing<RoundedRectangle>.offset + FocusRing<RoundedRectangle>.lineWidth)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Draws what the field shows with plain text. A `TextField` is hosted by UIKit, which `ImageRenderer` cannot draw
/// (it paints a placeholder block), so snapshots use this stand-in with the same font, padding and line limits.
private struct TextAreaStaticField: View {
    let placeholder: String
    let text: String
    let isEnabled: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Reserves the three-line minimum.
            Text(verbatim: "\n\n").font(UsoolFont.font(.bodyS)).hidden()
            Text(verbatim: text.isEmpty ? placeholder : text)
                .font(UsoolFont.font(.bodyS))
                .foregroundStyle(
                    text.isEmpty ? TextAreaPalette.placeholder : TextAreaPalette.text(isEnabled: isEnabled)
                )
                .lineLimit(TextArea.lineLimits.upperBound)
        }
        .padding(UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, minHeight: TextArea.minimumHeight, alignment: .topLeading)
    }
}

/// A field in a fixed state (previews and snapshots).
struct TextAreaFace: View {
    let label: String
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
            label: "Why are you learning this?", placeholder: "In your own words. This stays on your phone.",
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

#Preview("AX3") {
    ScrollView { TextAreaPreview(text: "To pray with my family.") }
        .dynamicTypeSize(.accessibility3)
}
#endif
