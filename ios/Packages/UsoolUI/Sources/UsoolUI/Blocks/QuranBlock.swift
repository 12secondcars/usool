import SwiftUI
import UsoolDesign

/// A passage of the Quran: the verified Arabic, an optional transliteration, the English and the reference
/// ("Quran 62:9"). Every string comes in from reviewed content and is shown exactly as given, including the verse
/// separators (U+06DD) that sit in the Arabic text. Show Arabic behaves as in `PhraseBlock`: off hides the Arabic and
/// offers a reveal link, and the transliteration and English stay.
public struct QuranBlock: View {
    /// Top to bottom, which is also the order VoiceOver reads; the reference comes last.
    enum Part: Equatable {
        case arabic, revealLink, transliteration, english, reference
    }

    private let reference: String
    private let arabic: String
    private let transliteration: String?
    private let english: String
    private let showArabic: Bool
    @State private var isRevealed: Bool

    public init(
        reference: String,
        arabic: String,
        transliteration: String? = nil,
        english: String,
        showArabic: Bool = true,
        startsRevealed: Bool = false
    ) {
        self.reference = reference
        self.arabic = arabic
        self.transliteration = transliteration
        self.english = english
        self.showArabic = showArabic
        _isRevealed = State(initialValue: startsRevealed)
    }

    var isArabicVisible: Bool { showArabic || isRevealed }

    private var panelParts: [ArabicPanel.Part] {
        ArabicPanel.parts(hasTransliteration: transliteration != nil, isArabicVisible: isArabicVisible)
    }

    var parts: [Part] {
        panelParts.map { part in
            switch part {
            case .arabic: .arabic
            case .revealLink: .revealLink
            case .transliteration: .transliteration
            case .english: .english
            }
        } + [.reference]
    }

    public var body: some View {
        Card {
            ArabicPanel(
                parts: panelParts, arabic: arabic, transliteration: transliteration, english: english,
                arabicStyle: .quran, onReveal: { isRevealed = true }
            )
            UsoolText(verbatim: reference, style: .micro, color: UsoolColor.Gold.s700)
        }
    }
}

#if DEBUG
#Preview("Four verses") {
    QuranBlock(
        reference: PreviewSamples.ikhlasHeading, arabic: PreviewSamples.ikhlasArabic,
        transliteration: PreviewSamples.ikhlasTransliteration, english: PreviewSamples.ikhlasEnglish
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Arabic hidden") {
    QuranBlock(
        reference: PreviewSamples.ikhlasHeading, arabic: PreviewSamples.ikhlasArabic,
        transliteration: PreviewSamples.ikhlasTransliteration, english: PreviewSamples.ikhlasEnglish,
        showArabic: false
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Seven verses, AX3") {
    ScrollView {
        QuranBlock(
            reference: "Al-Fatihah", arabic: PreviewSamples.longVerses,
            transliteration: PreviewSamples.fatihahTransliteration, english: PreviewSamples.fatihahEnglish
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
