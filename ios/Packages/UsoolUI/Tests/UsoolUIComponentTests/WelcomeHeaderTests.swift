import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

// G3-03: the header above each Welcome step (`Main.dc.html` lines 22 to 31).

@MainActor
@Suite("WelcomeHeader")
struct WelcomeHeaderTests {
    private var header: WelcomeHeader {
        WelcomeHeader(
            wordmark: PreviewSamples.openingWordmark, bismillah: PreviewSamples.openingBismillah,
            meaning: OnboardingSamples.welcomeBismillahMeaning
        )
    }

    /// VoiceOver hears one element, the Bismillah with its meaning; the logo and the wordmark are skipped.
    @Test func voiceOverHearsTheBismillahAndItsMeaningOnly() throws {
        let nodes = accessibilityNodes(of: header)
        try #require(!nodes.isEmpty, "the host exposed no accessibility tree")
        #expect(nodes.count == 1)
        let label = try #require(nodes.first?.label)
        #expect(label.contains(OnboardingSamples.welcomeBismillahMeaning))
        #expect(!label.contains(PreviewSamples.openingWordmark))
    }

    /// The frame's sizes: a 28 pt logo, the wordmark as a small title, the meaning in the gold capitals of a kicker.
    @Test func theStylesAreTheFramesOwn() {
        #expect(WelcomeHeader.wordmarkSize.logo == 28)
        #expect(WelcomeHeader.wordmarkSize.style == .titleS)
        #expect(WelcomeHeader.meaningStyle == .kicker)
        #expect(WelcomeHeader.meaningStyle.isUppercase)
        #expect(WelcomeHeader.arabicStyle == .l)
    }
}
