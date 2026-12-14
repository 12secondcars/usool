import SwiftUI
import UsoolDesign

/// Wraps `Text` with one of the 13 type styles from 03 §3.2. Fonts scale with Dynamic Type; so do the line
/// height and letter spacing. Text wraps rather than truncating.
///
/// Line height follows rule B (G2-26b, ADR 025). The prototype declares a `line-height` only on prose; labels,
/// kickers, tags, chips, buttons and one-line UI text render at the font's own line (CSS `normal`). So the default
/// leading is `.natural`, and a call site opts in to `.table` only where the frame it draws declares a line height.
public struct UsoolText: View {
    /// Which line the text is set on.
    public enum Leading: Sendable {
        /// The font's own line (Plus Jakarta Sans: 1.26 em), for a single line and for wrapped lines. Labels.
        case natural
        /// `lineHeight × size` from 03 §3.2, set with `.lineHeight(.exact(points:))`. Prose the design declares a line
        /// height for.
        case table
    }

    private let content: Text
    private let style: UsoolFont.Style
    private let weight: UsoolFonts.SansWeight?
    private let color: Color
    private let italic: Bool
    private let alignment: TextAlignment
    private let leading: Leading
    @ScaledMetric private var tracking: CGFloat

    private init(
        content: Text, style: UsoolFont.Style, weight: UsoolFonts.SansWeight?,
        color: Color, italic: Bool, alignment: TextAlignment, leading: Leading
    ) {
        self.leading = leading
        self.content = content
        self.style = style
        self.weight = weight
        self.color = color
        self.italic = italic
        self.alignment = alignment
        _tracking = ScaledMetric(wrappedValue: UsoolFont.tracking(style), relativeTo: style.relativeTo)
    }

    /// Copy that comes from a String Catalog key.
    public init(
        _ key: LocalizedStringKey,
        style: UsoolFont.Style = .body,
        weight: UsoolFonts.SansWeight? = nil,
        color: Color = UsoolColor.Text.primary,
        italic: Bool = false,
        alignment: TextAlignment = .leading,
        leading: Leading = .natural
    ) {
        self.init(
            content: Text(key), style: style, weight: weight, color: color, italic: italic, alignment: alignment,
            leading: leading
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
        leading: Leading = .natural
    ) {
        self.init(
            content: Text(verbatim: text), style: style, weight: weight, color: color, italic: italic,
            alignment: alignment, leading: leading
        )
    }

    @ViewBuilder private var sized: some View {
        let base = content
            .font(UsoolFont.font(style, weight: weight, italic: italic))
            .tracking(max(tracking, UsoolFont.ligatureFreeTracking))
        switch leading {
        case .natural: base
        case .table: base.usoolLineHeight(style)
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
