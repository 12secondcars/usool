import SwiftUI
import UsoolDesign

/// The inline markup lesson text may carry: `**bold**` and `*italic*` only (PRD §5.1, Content Spec §3).
/// Anything else, and any marker without a partner, stays as typed. The text itself is never changed.
enum InlineMarkup {
    struct Run: Equatable {
        var text: String
        var isBold = false
        var isItalic = false
    }

    static func runs(_ source: String) -> [Run] {
        let characters = Array(source)
        var runs: [Run] = []
        var buffer = ""
        var isBold = false
        var isItalic = false
        var index = 0

        func flush() {
            guard !buffer.isEmpty else { return }
            runs.append(Run(text: buffer, isBold: isBold, isItalic: isItalic))
            buffer = ""
        }

        /// A marker only opens when a partner follows it, so a lone `*` is just a character.
        func hasPartner(_ marker: [Character], after start: Int) -> Bool {
            var scan = start
            while scan + marker.count <= characters.count {
                if Array(characters[scan..<scan + marker.count]) == marker { return true }
                scan += 1
            }
            return false
        }

        while index < characters.count {
            let isDouble = characters[index] == "*" && index + 1 < characters.count && characters[index + 1] == "*"
            if isDouble, isBold || hasPartner(["*", "*"], after: index + 2) {
                flush()
                isBold.toggle()
                index += 2
            } else if isDouble {
                buffer.append("**")
                index += 2
            } else if characters[index] == "*", isItalic || hasPartner(["*"], after: index + 1) {
                flush()
                isItalic.toggle()
                index += 1
            } else {
                buffer.append(characters[index])
                index += 1
            }
        }
        flush()
        return runs
    }

    /// The text with the markers removed (what a reader sees and VoiceOver speaks).
    static func plain(_ source: String) -> String {
        runs(source).map(\.text).joined()
    }

    static func attributed(
        _ source: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight?
    ) -> AttributedString {
        var result = AttributedString()
        for run in runs(source) {
            var part = AttributedString(run.text)
            part.font = UsoolFont.font(style, weight: run.isBold ? .bold : weight, italic: run.isItalic)
            result += part
        }
        return result
    }
}

/// Lesson text with inline bold and italic, set in a `UsoolFont` style. Wraps rather than truncating and scales with
/// Dynamic Type like `UsoolText`. Public so a feature draws pack prose through the one markup parser, not its own.
public struct RichText: View {
    private let source: String
    private let style: UsoolFont.Style
    private let weight: UsoolFonts.SansWeight?
    private let color: Color
    private let lineHeight: UsoolText.LineHeight

    /// `lineHeight` is the declared one by default (prose). `.natural` keeps the font's own line, for large type
    /// that the design gives no declared line height (guide mode).
    public init(
        _ source: String,
        style: UsoolFont.Style = .body,
        weight: UsoolFonts.SansWeight? = nil,
        color: Color = UsoolColor.Text.body,
        lineHeight: UsoolText.LineHeight = .declared
    ) {
        self.source = source
        self.style = style
        self.weight = weight
        self.color = color
        self.lineHeight = lineHeight
    }

    @ViewBuilder private var text: some View {
        let text = Text(InlineMarkup.attributed(source, style: style, weight: weight)).usoolTracking(style)
        switch lineHeight {
        case .declared: text.usoolLineHeight(style)
        case .natural: text
        }
    }

    public var body: some View {
        text
            .foregroundStyle(color)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A text link with a 44 pt target: green, bold, no fill ("Show Arabic", "Previous: ..."). The title is already a
/// finished string, so it is never localised again.
struct InlineLinkButton: View {
    static let minimumHeight: CGFloat = 44

    let title: String
    var style: UsoolFont.Style = .bodyXS
    var alignment: Alignment = .leading
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            UsoolText(
                verbatim: title, style: style, weight: .bold, color: UsoolColor.Green.s700,
                alignment: alignment == .center ? .center : .leading
            )
            .padding(.vertical, UsoolSpace.scale[4])
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, alignment: alignment)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressOpacityButtonStyle())
    }
}

/// A pill button whose title is a finished string (a lesson title), in any `UsoolButton` variant.
struct VerbatimPillButton: View {
    let title: String
    var variant: UsoolButton.Variant = .primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            UsoolText(
                verbatim: title, style: variant.textStyle, weight: .bold,
                color: variant.foreground, alignment: .center
            )
        }
        .buttonStyle(UsoolButtonStyle(variant: variant))
    }
}

/// A wrapping row of views (chips). Lines break at the proposed width; every line is as tall as its tallest item.
struct FlowLayout: Layout {
    var spacing: CGFloat = UsoolSpace.scale[4]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arrangement = arrange(width: bounds.width, subviews: subviews)
        for (subview, origin) in zip(subviews, arrangement.origins) {
            // The same proposal the subview was measured with in `arrange`, so a label wider than the row wraps
            // inside its chip instead of being drawn on one line past the edge.
            subview.place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: ProposedViewSize(width: bounds.width, height: nil)
            )
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = []
        var lineX: CGFloat = 0
        var lineY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if lineX > 0, lineX + size.width > width {
                lineX = 0
                lineY += lineHeight + spacing
                lineHeight = 0
            }
            origins.append(CGPoint(x: lineX, y: lineY))
            lineX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
            widest = max(widest, lineX - spacing)
        }
        return (CGSize(width: widest, height: lineY + lineHeight), origins)
    }
}

#if DEBUG
#Preview("Bold and italic") {
    RichText("Plain text, **bold text** and *italic text*.")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Small muted, AX3") {
    RichText("Plain text, **bold text** and *italic text*.", style: .captionS, color: UsoolColor.Text.muted)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
#endif
