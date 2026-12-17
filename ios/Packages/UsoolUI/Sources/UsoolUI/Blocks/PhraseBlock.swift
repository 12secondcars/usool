import SwiftUI
import UsoolDesign

/// The Arabic, transliteration and English lines on the canvas panel inside a phrase or Quran card. When the
/// Arabic is hidden ("Show Arabic" is off) the panel opens with a reveal link in its place.
///
/// The panel draws exactly the parts it is given, top to bottom, which is also the order VoiceOver reads:
/// Arabic (spoken in the Arabic voice), transliteration, English.
///
/// `layout` has two variants of the same parts. `.stacked` is the lesson card's: the lines one under the other on the
/// canvas. `.compact` is the Heart screen's (`Heart.dc.html` lines 35 to 37): a green tint panel with the Arabic at
/// the leading side and, beside it, a column of the transliteration (bold, upright) over the meaning. From the
/// accessibility text sizes the compact row becomes one column, in the same order, because the text needs the width.
struct ArabicPanel: View {
    enum Part: Equatable {
        case arabic, revealLink, transliteration, english
    }

    enum Layout: Equatable {
        case stacked, compact
    }

    /// The compact panel's metrics, from the frame's 14 radius, 10 and 14 padding, 12 gap and 1 pt column gap, each
    /// as the nearest token (docs/11 lists the differences).
    static var compactRadius: CGFloat { UsoolRadius.m }
    static var compactPadding: (vertical: CGFloat, horizontal: CGFloat) { (UsoolSpace.scale[5], UsoolSpace.scale[7]) }
    static var compactGap: CGFloat { UsoolSpace.scale[6] }
    static var compactTextGap: CGFloat { UsoolSpace.scale[1] }

    /// The compact row stacks from the accessibility sizes (03 section 8).
    static func stacksCompact(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    let parts: [Part]
    let arabic: String
    let transliteration: String?
    let english: String
    let arabicStyle: UsoolFont.ArabicStyle
    var layout: Layout = .stacked
    let onReveal: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The parts for the given content and visibility, in reading order.
    static func parts(hasTransliteration: Bool, isArabicVisible: Bool) -> [Part] {
        [isArabicVisible ? .arabic : .revealLink] + (hasTransliteration ? [.transliteration] : []) + [.english]
    }

    @ViewBuilder private func view(of part: Part) -> some View {
        switch part {
        case .arabic:
            ArabicText(arabic, style: arabicStyle, color: UsoolColor.Green.s700)
        case .revealLink:
            InlineLinkButton(title: String(localized: "Show Arabic", bundle: .module), action: onReveal)
        case .transliteration:
            if layout == .compact {
                UsoolText(verbatim: transliteration ?? "", style: .caption, weight: .bold, color: UsoolColor.Green.s900)
            } else {
                UsoolText(
                    verbatim: transliteration ?? "", style: .bodyXS, weight: .semibold,
                    color: UsoolColor.Green.s900, italic: true, lineHeight: .declared
                )
            }
        case .english:
            if layout == .compact {
                UsoolText(verbatim: english, style: .micro, weight: .regular, color: UsoolColor.Text.secondary)
            } else {
                UsoolText(verbatim: english, style: .bodyXS, color: UsoolColor.Text.secondary, lineHeight: .declared)
            }
        }
    }

    private var stackedBody: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            ForEach(parts, id: \.self) { part in view(of: part) }
        }
        .padding(.horizontal, UsoolSpace.scale[7])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.canvas))
    }

    /// The Arabic, or the link that reveals it, which opens the row (and the column when it stacks).
    @ViewBuilder private var arabicSlot: some View {
        if parts.contains(.arabic) { view(of: .arabic) }
        if parts.contains(.revealLink) { view(of: .revealLink) }
    }

    /// The transliteration over the meaning, 1 pt apart in the frame.
    private var textColumn: some View {
        VStack(alignment: .leading, spacing: Self.compactTextGap) {
            if parts.contains(.transliteration) { view(of: .transliteration) }
            if parts.contains(.english) { view(of: .english) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var compactContent: some View {
        if Self.stacksCompact(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                arabicSlot
                textColumn
            }
        } else {
            HStack(alignment: .center, spacing: Self.compactGap) {
                // The Arabic keeps its own width on one line; the text wraps in what is left.
                arabicSlot.fixedSize(horizontal: true, vertical: false)
                textColumn
            }
        }
    }

    private var compactBody: some View {
        compactContent
            .padding(.horizontal, Self.compactPadding.horizontal)
            .padding(.vertical, Self.compactPadding.vertical)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Self.compactRadius, style: .continuous)
                    .fill(UsoolColor.Surface.greenTint)
            )
    }

    var body: some View {
        switch layout {
        case .stacked: stackedBody
        case .compact: compactBody
        }
    }
}

/// One line of a lesson the reader says aloud: Arabic, transliteration, English and where it comes from.
/// Values in, nothing fetched. With `showArabic` false the Arabic is hidden and a "Show Arabic" link reveals it in
/// place (PRD §6.5); the transliteration and English always stay.
public struct PhraseBlock: View {
    /// Top to bottom, which is also the order VoiceOver reads; the source line comes last.
    enum Part: Equatable {
        case arabic, revealLink, transliteration, english, source
    }

    private let arabic: String
    private let transliteration: String
    private let english: String
    private let source: String?
    private let showArabic: Bool
    private let arabicStyle: UsoolFont.ArabicStyle
    @State private var isRevealed: Bool

    /// - Parameters:
    ///   - showArabic: the user's "Show Arabic" setting.
    ///   - startsRevealed: the state a freshly shown block starts in (previews and snapshots).
    public init(
        arabic: String,
        transliteration: String,
        english: String,
        source: String? = nil,
        showArabic: Bool = true,
        arabicStyle: UsoolFont.ArabicStyle = .m,
        startsRevealed: Bool = false
    ) {
        self.arabic = arabic
        self.transliteration = transliteration
        self.english = english
        self.source = source
        self.showArabic = showArabic
        self.arabicStyle = arabicStyle
        _isRevealed = State(initialValue: startsRevealed)
    }

    var isArabicVisible: Bool { showArabic || isRevealed }

    private var panelParts: [ArabicPanel.Part] {
        ArabicPanel.parts(hasTransliteration: true, isArabicVisible: isArabicVisible)
    }

    var parts: [Part] {
        panelParts.map { part in
            switch part {
            case .arabic: .arabic
            case .revealLink: .revealLink
            case .transliteration: .transliteration
            case .english: .english
            }
        } + (source == nil ? [] : [.source])
    }

    public var body: some View {
        Card {
            ArabicPanel(
                parts: panelParts, arabic: arabic, transliteration: transliteration, english: english,
                arabicStyle: arabicStyle, onReveal: { isRevealed = true }
            )
            if let source {
                UsoolText(verbatim: source, style: .micro, weight: .semibold, color: UsoolColor.Text.muted)
            }
        }
    }
}

#if DEBUG
#Preview("Shown") {
    PhraseBlock(
        arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
        english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Arabic hidden") {
    PhraseBlock(
        arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
        english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource, showArabic: false
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Revealed") {
    PhraseBlock(
        arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
        english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource,
        showArabic: false, startsRevealed: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Short, no source") {
    PhraseBlock(
        arabic: PreviewSamples.takbir, transliteration: PreviewSamples.takbirTransliteration,
        english: PreviewSamples.takbirEnglish, arabicStyle: .quran
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Shown, AX5") {
    ScrollView {
        PhraseBlock(
            arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
            english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
