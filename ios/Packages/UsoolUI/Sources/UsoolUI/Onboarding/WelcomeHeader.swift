import SwiftUI
import UsoolDesign

/// The top of every Welcome step (`Main.dc.html` lines 22 to 31): the small logo and the wordmark, then the
/// Bismillah in Amiri and its meaning in gold capitals. `WelcomeStep` draws the step label and what follows. Every
/// word comes from the caller; the Arabic is passed through untouched.
public struct WelcomeHeader: View {
    /// The logo's side, as the frame draws it.
    static var logoSize: CGFloat { 28 }
    static var wordmarkStyle: UsoolFont.Style { .titleS }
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
            HStack(spacing: UsoolSpace.scale[5]) {
                WelcomeMark()
                UsoolText(verbatim: wordmark, style: Self.wordmarkStyle, color: UsoolColor.Green.s700)
            }
            // The name is the app's own; VoiceOver hears it from the screen title, so the row stays quiet.
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                ArabicText(bismillah, style: Self.arabicStyle, color: UsoolColor.Brand.green)
                UsoolText(verbatim: meaning, style: Self.meaningStyle, color: UsoolColor.Gold.s700)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The logo on a light screen: green outline squares around a gold dot (the Opening's mark, recoloured as the
/// frame draws it).
struct WelcomeMark: View {
    var body: some View {
        ZStack {
            OpeningSquares().stroke(UsoolColor.Brand.green, lineWidth: 1.6 * WelcomeHeader.logoSize / 24)
            OpeningCircle(radius: 2.4).fill(UsoolColor.Brand.gold)
        }
        .frame(width: WelcomeHeader.logoSize, height: WelcomeHeader.logoSize)
        .accessibilityIgnoresInvertColors()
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
