import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("OfflineBanner")
struct OfflineBannerTests {
    private typealias Samples = PreviewSamples

    private var banner: some View {
        OfflineBanner(message: Samples.resource(Samples.bannerOffline)).padding(20)
    }

    // Snapshots

    @Test func atDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: banner, name: "offlinebanner", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: banner, name: "offlinebanner", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // No word breaks in the middle, measured on the rendered view at AX5 on 375 pt

    private func growth(word: String) -> CGFloat {
        WordFit.heightGrowth(ofWord: word) { OfflineBanner(message: Samples.resource($0)).padding(20) }
    }

    @Test func theWidestWordOfTheOfflineLineStaysWholeAtAX5OnTheNarrowWidth() {
        let widest = WordFit.widestWord(in: Samples.bannerOffline, style: .bodyS, textSize: .ax5).word
        #expect(growth(word: widest) == 0, "\(widest)")
    }

    @Test func aWordWiderThanTheBannerDoesGrowIt() {  // positive control for the test above
        #expect(growth(word: String(repeating: "W", count: 60)) > 0)
    }

    // Accessibility, read off the view

    @Test func theBannerIsOneCombinedTextElementWithAHiddenIconAndNoButton() {
        let probe = ViewProbe(OfflineBanner(message: Samples.resource(Samples.bannerOffline)))
        #expect(probe.everyImageIsHidden)
        let combined = probe.attachments.filter { $0.behavior?.lowercased().contains("combine") == true }
        #expect(combined.contains { $0.texts == [Samples.bannerOffline] })
        #expect(probe.buttons.isEmpty)
        #expect(!probe.hasHeader(containing: Samples.bannerOffline))
        // Positive control: the probe does see a header trait when one is applied.
        let headed = ViewProbe(
            OfflineBanner(message: Samples.resource(Samples.bannerOffline)).accessibilityAddTraits(.isHeader)
        )
        #expect(headed.hasHeader(containing: Samples.bannerOffline))
    }

    @Test func textAndIconMeetContrastOnTheFill() {
        #expect(Contrast.ratio(OfflineBannerMetrics.textColor, OfflineBannerMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(OfflineBannerMetrics.iconColor, OfflineBannerMetrics.fill) >= 3)
    }
}
