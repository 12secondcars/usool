import SwiftUI
import UsoolDesign

/// Wraps `Text` with one of the 13 type styles from 03 §3.2. Fonts scale with Dynamic Type; so do the line
/// height and letter spacing. Text wraps rather than truncating.
///
/// Tracking is the table's own (-0.01 em on `titleM`, `titleS` and `headline`, -0.02 em on `display` and `titleL`).
/// Any non-zero tracking, negative included, already turns the "fi" and "fl" ligatures off (PRD §9 #14), so the
/// `ligatureFreeTracking` hairline only stands in where the table has none (G2-50).
///
/// Line height follows rule B (G2-26b, ADR 025). The prototype declares a `line-height` only on prose; labels,
/// kickers, tags, chips, buttons and one-line UI text render at the font's own line (CSS `normal`). So the default
/// is `lineHeight: .natural`, and a call site opts in to `lineHeight: .declared` only where the frame it draws
/// declares a line height.
public struct UsoolText: View {
    /// Which line the text is set on.
    public enum LineHeight: Sendable {
        /// The font's own line (Plus Jakarta Sans: 1.26 em), for a single line and for wrapped lines. Labels.
        case natural
        /// The line height the design declares, `lineHeight × size` from 03 §3.2, set with
        /// `.lineHeight(.exact(points:))`. Prose, list items, table cells and anything else the frame declares a line
        /// height for.
        case declared
    }

    private let content: Text
    private let style: UsoolFont.Style
    private let weight: UsoolFonts.SansWeight?
    private let color: Color
    private let italic: Bool
    private let alignment: TextAlignment
    private let lineHeight: LineHeight
    private let baseTracking: CGFloat
    /// `ScaledMetric` rounds what it returns to the device pixel (1/3 pt), which would turn -0.22 pt into -0.33 pt.
    /// So it scales a large reference, and the tracking is multiplied by the exact ratio.
    @ScaledMetric private var trackingReference: CGFloat
    private static let trackingReferenceValue: CGFloat = 1000

    private init(
        content: Text, style: UsoolFont.Style, weight: UsoolFonts.SansWeight?,
        color: Color, italic: Bool, alignment: TextAlignment, lineHeight: LineHeight
    ) {
        self.lineHeight = lineHeight
        self.content = content
        self.style = style
        self.weight = weight
        self.color = color
        self.italic = italic
        self.alignment = alignment
        baseTracking = UsoolFont.tracking(style)
        _trackingReference = ScaledMetric(wrappedValue: Self.trackingReferenceValue, relativeTo: style.relativeTo)
    }

    /// Copy that comes from a String Catalog key.
    public init(
        _ key: LocalizedStringKey,
        style: UsoolFont.Style = .body,
        weight: UsoolFonts.SansWeight? = nil,
        color: Color = UsoolColor.Text.primary,
        italic: Bool = false,
        alignment: TextAlignment = .leading,
        lineHeight: LineHeight = .natural
    ) {
        self.init(
            content: Text(key), style: style, weight: weight, color: color, italic: italic, alignment: alignment,
            lineHeight: lineHeight
        )
    }

    /// Copy that is already a finished string (lesson text, dates, names). Never localised again.
    public init(
        verbatim text: String,
        style: UsoolFont.Style = .body,
        weight: UsoolFonts.SansWeight? = nil,
        color: Color = UsoolColor.Text.primary,
        italic: Bool = false,
        alignment: TextAlignment = .leading,
        lineHeight: LineHeight = .natural
    ) {
        self.init(
            content: Text(verbatim: text), style: style, weight: weight, color: color, italic: italic,
            alignment: alignment, lineHeight: lineHeight
        )
    }

    private var tracking: CGFloat {
        baseTracking == 0
            ? UsoolFont.ligatureFreeTracking
            : baseTracking * trackingReference / Self.trackingReferenceValue
    }

    @ViewBuilder private var sized: some View {
        let base = content
            .font(UsoolFont.font(style, weight: weight, italic: italic))
            .tracking(tracking)
        switch lineHeight {
        case .natural: base
        case .declared: base.usoolLineHeight(style)
        }
    }

    public var body: some View {
        sized
            .textCase(style.isUppercase ? .uppercase : nil)
            .foregroundStyle(color)
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview("Styles") {
    ScrollView {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(UsoolFont.Style.allCases, id: \.self) { style in
                UsoolText(verbatim: "\(style) sample text", style: style)
            }
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Styles, AX3") {
    ScrollView {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(UsoolFont.Style.allCases, id: \.self) { style in
                UsoolText(verbatim: "\(style) sample text", style: style)
            }
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Italic and weights") {
    VStack(alignment: .leading, spacing: 8) {
        UsoolText(verbatim: "Transliteration in italic", style: .body, weight: .semibold, italic: true)
        UsoolText(verbatim: "Option label in bold", style: .body, weight: .bold)
        UsoolText(verbatim: "Next prayer", style: .kicker, color: UsoolColor.Gold.s700)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Line height: natural beside declared") {
    HStack(alignment: .top, spacing: 16) {
        VStack(alignment: .leading, spacing: 6) {
            UsoolText(verbatim: "natural", style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(
                verbatim: "Prayer is the first thing a Muslim is asked about, and the one thing that holds the rest "
                    + "together. Start small and keep it steady.",
                style: .body, lineHeight: .natural
            )
        }
        VStack(alignment: .leading, spacing: 6) {
            UsoolText(verbatim: "declared", style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(
                verbatim: "Prayer is the first thing a Muslim is asked about, and the one thing that holds the rest "
                    + "together. Start small and keep it steady.",
                style: .body, lineHeight: .declared
            )
        }
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}
