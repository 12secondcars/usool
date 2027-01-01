import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("BackHeader")
struct BackHeaderTests {
    private var gallery: some View {
        VStack(alignment: .leading, spacing: 20) {
            BackHeader(backLabel: "Back to prayer times", kicker: "Prayer", title: "Qiblah compass", onBack: {})
            BackHeader(backLabel: "Back to Words", kicker: "Stage 2 · Belief", onBack: {})
            BackHeader(backLabel: "Back", title: "The four schools", onBack: {})
        }
        .padding(20)
    }

    @Test func kickerAndTitleKickerOnlyAndTitleOnlyAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "backheader")
    }

    @Test func atAX5OnTheSmallPhone() {
        assertSnapshot(
            of: BackHeader(
                backLabel: "Back to prayer times", kicker: "Prayer", title: "Qiblah compass", onBack: {}
            ).padding(20),
            name: "backheader", sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    @Test func theBackButtonFires() {
        var taps = 0
        BackHeader(backLabel: "Back", title: "Qiblah compass", onBack: { taps += 1 }).back()
        #expect(taps == 1)
    }

    @Test func theKickerIsSmallGoldTextThatMeetsContrast() {
        #expect(BackHeader.kickerColor == UsoolColor.Gold.s700)
        #expect(Contrast.ratio(BackHeader.kickerColor, UsoolColor.Surface.canvas) >= 4.5)
    }

    @Test func voiceOverHearsTheLabelledButtonThenTheKickerThenTheTitleAsAHeader() throws {
        let nodes = accessibilityNodes(
            of: BackHeader(backLabel: "Back to prayer times", kicker: "Prayer", title: "Qiblah compass", onBack: {})
        )
        #expect(nodes.map(\.label) == ["Back to prayer times", "Prayer", "Qiblah compass"])
        #expect(nodes[0].traits.contains(.button))
        #expect(nodes[2].traits.contains(.header))
    }
}
