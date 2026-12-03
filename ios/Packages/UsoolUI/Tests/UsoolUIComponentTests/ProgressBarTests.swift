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

    @Test func fillsUseTheBrandColoursOnTheTrack() {
        #expect(ProgressBar.Style.green.fill == UsoolColor.Brand.green)
        #expect(ProgressBar.Style.gold.fill == UsoolColor.Brand.gold)
        #expect(ProgressBar.trackColor == UsoolColor.track)
    }
}
