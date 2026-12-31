import SwiftUI
import UsoolDesign

/// The top of every Welcome step (`Main.dc.html` lines 22 to 31): the small logo and the wordmark, then the
/// Bismillah in Amiri and its meaning in gold capitals. `WelcomeStep` draws the step label and what follows. Every
/// word comes from the caller; the Arabic is passed through untouched.
public struct WelcomeHeader: View {
    static var wordmarkSize: UsoolWordmark.Size { .regular }
    static var meaningStyle: UsoolFont.Style { .kicker }
    static var arabicStyle: UsoolFont.ArabicStyle { .l }

    private let wordmark: String
    private let bismillah: String
    private let meaning: String

    public init(wordmark: String, bismillah: String, meaning: String) {
        self.wordmark = wordmark
        self.bismillah = bismillah
        self.meaning = meaning
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            // The name is the app's own; VoiceOver hears it from the screen title, so the row stays quiet.
            UsoolWordmark(wordmark, size: Self.wordmarkSize)
            VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                ArabicText(bismillah, style: Self.arabicStyle, color: UsoolColor.Brand.green)
                UsoolText(verbatim: meaning, style: Self.meaningStyle, color: UsoolColor.Gold.s700)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
#Preview("Welcome header") {
    WelcomeHeader(
        wordmark: PreviewSamples.openingWordmark, bismillah: PreviewSamples.openingBismillah,
        meaning: OnboardingSamples.welcomeBismillahMeaning
    )
    .padding()
    .background(UsoolColor.Surface.canvas)
}
#endif
