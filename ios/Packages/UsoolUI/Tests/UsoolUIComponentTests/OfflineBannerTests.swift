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

    // No word breaks in the middle

    @Test func theOfflineLineFitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let iconWidth = OfflineBannerMetrics.glyphLimit + OfflineBannerMetrics.spacing
        let textWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * OfflineBannerMetrics.padding - iconWidth
        let widest = WordFit.widestWord(in: Samples.bannerOffline, style: .bodyS, textSize: .ax5)
        #expect(widest.width <= textWidth, "\(widest.word) is \(widest.width) pt in \(textWidth) pt")
    }

    // Accessibility

    @Test func theBannerReadsAsOneStaticTextAndTheIconIsDecorative() {
        #expect(OfflineBanner.iconIsDecorative)
        #expect(OfflineBanner.traits.isEmpty)
    }

    @Test func textAndIconMeetContrastOnTheFill() {
        #expect(Contrast.ratio(OfflineBannerMetrics.textColor, OfflineBannerMetrics.fill) >= 4.5)
        #expect(Contrast.ratio(OfflineBannerMetrics.iconColor, OfflineBannerMetrics.fill) >= 3)
    }
}
