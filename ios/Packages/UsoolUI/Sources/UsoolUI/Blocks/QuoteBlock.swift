import SwiftUI
import UsoolDesign

/// A short quotation in English (a Quran verse or a hadith) with where it comes from. It has no Arabic line, so
/// the Show Arabic setting does not apply to it. Text and reference come in from reviewed content.
public struct QuoteBlock: View {
    private let text: String
    private let reference: String

    public init(text: String, reference: String) {
        self.text = text
        self.reference = reference
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            UsoolText(
                verbatim: text, style: .body, weight: .semibold, color: UsoolColor.Green.s900, lineHeight: .declared
            )
            UsoolText(verbatim: reference, style: .micro, color: UsoolColor.Gold.s700)
        }
        .padding(.horizontal, UsoolSpace.scale[8])
        .padding(.vertical, UsoolSpace.scale[7])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.canvas))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Quran") {
    QuoteBlock(text: PreviewSamples.quoteText, reference: PreviewSamples.quoteReference)
        .padding(20)
        .background(UsoolColor.Surface.card)
}

#Preview("Quran, AX5") {
    ScrollView {
        QuoteBlock(text: PreviewSamples.quoteText, reference: PreviewSamples.quoteReference).padding(20)
    }
    .background(UsoolColor.Surface.card)
    .dynamicTypeSize(.accessibility5)
}
#endif
