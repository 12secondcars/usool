import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ProgressBar")
struct ProgressBarTests {
    private var gallery: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProgressBar(value: 0, style: .green)
            ProgressBar(value: 0.27, style: .green)
            ProgressBar(value: 0.6, style: .gold, thickness: .regular)
            ProgressBar(value: 1, style: .green, thickness: .regular)
            ProgressBar(value: 0.45, style: .gold)
        }
        .padding(20)
    }

    @Test func greenAndGoldAtBothThicknessesAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "progressbar_variants")
    }

    @Test func valuesAreClampedToZeroToOne() {
        #expect(ProgressBar(value: -0.5).clamped == 0)
        #expect(ProgressBar(value: 1.7).clamped == 1)
        #expect(ProgressBar(value: 0.4).clamped == 0.4)
        #expect(ProgressBar(value: .nan).clamped == 0)
        #expect(ProgressBar(value: .infinity).clamped == 1)
    }

    @Test func overAndUnderRangeRenderLikeTheLimits() {
        assertSnapshot(
            of: VStack(spacing: 8) { ProgressBar(value: 2); ProgressBar(value: -1) }.padding(20),
            name: "progressbar_clamped",
            sizes: [.standard]
        )
    }

    @Test func accessibilityValueReadsNPercent() {
        #expect(ProgressBar(value: 0.27).percent == 27)
        #expect(ProgressBar(value: 0.275).percent == 28)
        #expect(ProgressBar(value: 2).percent == 100)
        #expect(ProgressBar(value: 0.27).accessibilityText == "27 percent")
        #expect(ProgressBar(value: -3).accessibilityText == "0 percent")
    }

    @Test func thicknessIsFiveOrSixPoints() {
        #expect(ProgressBar.Thickness.compact.points == 5)
        #expect(ProgressBar.Thickness.regular.points == 6)
    }

    @Test func continuousFillsUseGreen700AndGold() {
        #expect(ProgressBar.Style.green.fill == UsoolColor.Green.s700)
        #expect(ProgressBar.Style.gold.fill == UsoolColor.Brand.gold)
        #expect(ProgressBar.trackColor == UsoolColor.track)
    }

    /// The prototype draws every continuous bar on a light surface in `#007A00` (Home.dc.html:72); brand green
    /// `#009000` is for the segmented lesson bars and the Opening bar on black. Read from the rendered pixels.
    @Test func aRenderedGreenBarIsDrawnInGreen700() throws {
        let probe = try #require(PixelProbe(ProgressBar(value: 1).padding(20)))
        let fill = probe.color(x: 100, y: 22.5)
        #expect(fill == PixelProbe.RGB(UsoolColor.Green.s700), "drew \(fill)")
        #expect(fill != PixelProbe.RGB(UsoolColor.Brand.green))
    }

    @Test func aRenderedGoldBarIsDrawnInBrandGold() throws {
        let probe = try #require(PixelProbe(ProgressBar(value: 1, style: .gold).padding(20)))
        #expect(probe.color(x: 100, y: 22.5) == PixelProbe.RGB(UsoolColor.Brand.gold))
    }
}
