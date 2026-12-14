import SwiftUI
import UsoolDesign

/// The Arabic, transliteration and English lines on the canvas panel inside a phrase or Quran card. When the
/// Arabic is hidden ("Show Arabic" is off) the panel opens with a reveal link in its place.
///
/// The panel draws exactly the parts it is given, top to bottom, which is also the order VoiceOver reads:
/// Arabic (spoken in the Arabic voice), transliteration, English.
struct ArabicPanel: View {
    enum Part: Equatable {
        case arabic, revealLink, transliteration, english
    }

    let parts: [Part]
    let arabic: String
    let transliteration: String?
    let english: String
    let arabicStyle: UsoolFont.ArabicStyle
    let onReveal: () -> Void

    /// The parts for the given content and visibility, in reading order.
    static func parts(hasTransliteration: Bool, isArabicVisible: Bool) -> [Part] {
        [isArabicVisible ? .arabic : .revealLink] + (hasTransliteration ? [.transliteration] : []) + [.english]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            ForEach(parts, id: \.self) { part in
                switch part {
                case .arabic:
                    ArabicText(arabic, style: arabicStyle, color: UsoolColor.Green.s700)
                case .revealLink:
                    InlineLinkButton(title: String(localized: "Show Arabic", bundle: .module), action: onReveal)
                case .transliteration:
                    UsoolText(
                        verbatim: transliteration ?? "", style: .bodyXS, weight: .semibold,
                        color: UsoolColor.Green.s900, italic: true, lineHeight: .declared
                    )
                case .english:
                    UsoolText(
                        verbatim: english, style: .bodyXS, color: UsoolColor.Text.secondary, lineHeight: .declared
                    )
                }
            }
        }
        .padding(.horizontal, UsoolSpace.scale[7])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.canvas))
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
