import SwiftUI
import UsoolDesign

/// One step of the prayer in Large steps (PRD 6.8: one step per screen, Arabic optional, transliteration at 24 pt;
/// a new screen with no frame): the pack's label ("Step 4 of 12 · Bowing"), the title at display size, the
/// instruction in large type, then each thing to say: the Arabic (when shown), the transliteration at 24 pt and the
/// English. Everything comes in from reviewed content.
public struct LargeStepPage: View {
    private let label: String
    private let title: String
    private let text: String
    private let phrases: [PrayerStep.Phrase]
    private let showArabic: Bool

    public init(label: String, title: String, text: String, phrases: [PrayerStep.Phrase], showArabic: Bool) {
        self.label = label
        self.title = title
        self.text = text
        self.phrases = phrases
        self.showArabic = showArabic
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                UsoolText(verbatim: label, style: .headline, weight: .bold, color: UsoolColor.Green.s700)
                UsoolText(verbatim: title, style: .display)
                    .accessibilityAddTraits(.isHeader)
            }
            RichText(text, style: .titleS, weight: .regular, lineHeight: .natural)
            ForEach(Array(phrases.enumerated()), id: \.offset) { _, phrase in
                VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                    if showArabic {
                        ArabicText(phrase.arabic, style: .l)
                    }
                    UsoolText(verbatim: phrase.transliteration, style: .transliterationL)
                    UsoolText(verbatim: phrase.english, style: .titleS, weight: .regular, color: UsoolColor.Text.body)
                }
                .padding(UsoolSpace.scale[8])
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.greenTint)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
#Preview("Standing, Arabic shown") {
    ScrollView {
        LargeStepPage(
            label: PreviewSamples.prayerStep1Label, title: PreviewSamples.prayerStep1Title,
            text: PreviewSamples.prayerStep1Body, phrases: [PreviewSamples.takbirPhrase], showArabic: true
        )
        .padding(22)
    }
}

#Preview("Arabic hidden, AX3") {
    ScrollView {
        LargeStepPage(
            label: PreviewSamples.prayerStep6Label, title: PreviewSamples.prayerStep6Title,
            text: PreviewSamples.prayerStep6Body, phrases: [PreviewSamples.sujudPhrase], showArabic: false
        )
        .padding(22)
    }
    .dynamicTypeSize(.accessibility3)
}
#endif
