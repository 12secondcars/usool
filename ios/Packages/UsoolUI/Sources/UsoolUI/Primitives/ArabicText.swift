import SwiftUI
import UsoolDesign

/// Arabic text in Amiri. Right-to-left layout is set on this view only (the screen stays left-to-right), the run
/// is tagged `accessibilitySpeechLanguage = "ar"` for VoiceOver, and line spacing is generous so tashkeel never
/// collides (03 §3.3). The text is passed in from reviewed content; this view never edits it.
public struct ArabicText: View {
    static let layoutDirection: LayoutDirection = .rightToLeft
    static let speechLanguage = "ar"

    private let text: String
    private let style: UsoolFont.ArabicStyle
    private let color: Color
    let isHidden: Bool
    private let isCentered: Bool
    @ScaledMetric private var lineSpacing: CGFloat

    public init(
        _ text: String,
        style: UsoolFont.ArabicStyle = .m,
        color: Color = UsoolColor.Text.primary,
        isHidden: Bool = false,
        isCentered: Bool = false
    ) {
        self.text = text
        self.style = style
        self.color = color
        self.isHidden = isHidden
        self.isCentered = isCentered
        _lineSpacing = ScaledMetric(wrappedValue: UsoolFont.arabicLineSpacing(style), relativeTo: style.relativeTo)
    }

    static func attributed(_ text: String) -> AttributedString {
        var attributed = AttributedString(text)
        attributed.speechLanguage = speechLanguage
        return attributed
    }

    public var body: some View {
        if !isHidden {
            Text(Self.attributed(text))
                .font(UsoolFont.arabic(style))
                .lineSpacing(lineSpacing)
                .foregroundStyle(color)
                .environment(\.layoutDirection, Self.layoutDirection)
                .environment(\.locale, Locale(identifier: Self.speechLanguage))
                .multilineTextAlignment(isCentered ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: isCentered ? .center : .trailing)
        }
    }
}

extension ArabicText {
    var baseLineSpacing: CGFloat { UsoolFont.arabicLineSpacing(style) }
    /// The text as given, for tests that read what a view shows in order.
    var plainText: String { text }
}

#if DEBUG
#Preview("Styles") {
    VStack(alignment: .trailing, spacing: 12) {
        ArabicText(PreviewSamples.asr, style: .l)
        ArabicText(PreviewSamples.bismillah, style: .m)
        ArabicText(PreviewSamples.takbir, style: .s)
        ArabicText(PreviewSamples.bismillah, style: .quran)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Quran, long, AX5") {
    ScrollView {
        ArabicText(PreviewSamples.longVerses, style: .quran).padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}

#Preview("Centred") {
    ArabicText(PreviewSamples.bismillah, style: .l, isCentered: true)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Hidden") {
    ArabicText(PreviewSamples.takbir, style: .m, isHidden: true)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}
#endif
