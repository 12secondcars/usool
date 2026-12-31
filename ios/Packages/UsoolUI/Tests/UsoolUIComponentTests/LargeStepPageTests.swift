import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G3-10: one prayer step in Large steps.
@MainActor
@Suite("LargeStepPage")
struct LargeStepPageTests {
    private typealias Samples = PreviewSamples

    private func page(showArabic: Bool) -> LargeStepPage {
        LargeStepPage(
            label: Samples.prayerStep6Label, title: Samples.prayerStep6Title, text: Samples.prayerStep6Body,
            phrases: [Samples.sujudPhrase], showArabic: showArabic
        )
    }

    @Test func arabicShownAndHiddenAtDefaultAndAX3() {
        let pages = VStack(spacing: 32) { page(showArabic: true); page(showArabic: false) }
        assertSnapshot(of: pages.padding(20), name: "largesteppage_variants")
    }

    @Test func wrapsWithoutClippingAtAX5() {
        assertSnapshot(
            of: page(showArabic: true).padding(20), name: "largesteppage_ax5", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("The transliteration is 24 pt (PRD 6.8)")
    func transliterationIs24Points() {
        #expect(UsoolFont.Style.transliterationL.size == 24)
    }

    @Test("With Arabic hidden, no Arabic is drawn or spoken")
    func hiddenArabicIsNotInTheTree() {
        let shown = accessibilityNodes(of: page(showArabic: true).padding(20))
        let hidden = accessibilityNodes(of: page(showArabic: false).padding(20))
        #expect(shown.contains { $0.label == Samples.sujudPhrase.arabic })
        #expect(!hidden.contains { $0.label == Samples.sujudPhrase.arabic })
        #expect(hidden.contains { $0.label == Samples.sujudPhrase.transliteration })
    }
}
