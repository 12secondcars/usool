import SwiftUI
import UsoolDesign

/// Wraps `Text` with one of the 13 type styles from 03 §3.2. Fonts scale with Dynamic Type; so do the line
/// spacing and letter spacing. Text wraps rather than truncating.
public struct UsoolText: View {
    private let content: Text
    private let style: UsoolFont.Style
    private let weight: UsoolFonts.SansWeight?
    private let color: Color
    private let italic: Bool
    private let alignment: TextAlignment
    @ScaledMetric private var lineSpacing: CGFloat
    @ScaledMetric private var tracking: CGFloat

    private init(
        content: Text, style: UsoolFont.Style, weight: UsoolFonts.SansWeight?,
        color: Color, italic: Bool, alignment: TextAlignment
    ) {
        self.content = content
        self.style = style
        self.weight = weight
        self.color = color
        self.italic = italic
        self.alignment = alignment
        _lineSpacing = ScaledMetric(wrappedValue: UsoolFont.lineSpacing(style), relativeTo: style.relativeTo)
        _tracking = ScaledMetric(wrappedValue: UsoolFont.tracking(style), relativeTo: style.relativeTo)
    }

    /// Copy that comes from a String Catalog key.
    public init(
        _ key: LocalizedStringKey,
        style: UsoolFont.Style = .body,
        weight: UsoolFonts.SansWeight? = nil,
        color: Color = UsoolColor.Text.primary,
        italic: Bool = false,
        alignment: TextAlignment = .leading
    ) {
        self.init(
            content: Text(key), style: style, weight: weight, color: color, italic: italic, alignment: alignment
        )
    }

    /// Copy that is already a finished string (lesson text, dates, names). Never localised again.
    public init(
        verbatim text: String,
        style: UsoolFont.Style = .body,
        weight: UsoolFonts.SansWeight? = nil,
        color: Color = UsoolColor.Text.primary,
        italic: Bool = false,
        alignment: TextAlignment = .leading
    ) {
        self.init(
            content: Text(verbatim: text), style: style, weight: weight, color: color, italic: italic,
            alignment: alignment
        )
    }

    public var body: some View {
        content
            .font(UsoolFont.font(style, weight: weight, italic: italic))
            .tracking(max(tracking, UsoolFont.ligatureFreeTracking))
            .lineSpacing(lineSpacing)
            .textCase(style.isUppercase ? .uppercase : nil)
            .foregroundStyle(color)
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension UsoolText {
    var baseLineSpacing: CGFloat { UsoolFont.lineSpacing(style) }
    var baseTracking: CGFloat { UsoolFont.tracking(style) }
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
