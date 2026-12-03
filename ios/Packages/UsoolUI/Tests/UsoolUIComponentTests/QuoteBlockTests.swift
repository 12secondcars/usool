import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("QuoteBlock")
struct QuoteBlockTests {
    private var quote: some View {
        QuoteBlock(text: PreviewSamples.quoteText, reference: PreviewSamples.quoteReference)
            .padding(20)
            .background(UsoolColor.Surface.card)
    }

    @Test func quranQuoteAtDefaultAndAX3() {
        assertSnapshot(of: quote, name: "quoteblock_quran")
    }

    @Test func wrapsWithoutClippingAtAX5() {
        assertSnapshot(of: quote, name: "quoteblock_quran", sizes: [.ax5])
    }

    @Test func referenceIsTheOneGivenInTheData() {
        #expect(PreviewSamples.quoteReference == "Quran 62:9")
    }

    @Test func textAndReferenceMeetContrastOnTheCanvas() {
        #expect(Contrast.ratio(UsoolColor.Green.s900, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Gold.s700, UsoolColor.Surface.canvas) >= 4.5)
    }
}
