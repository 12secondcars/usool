import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

// G3-04: the tour's preview pictures and the wordmark row are decoration (`aria-hidden` in TourBody.dc.html).

@MainActor
@Suite("TourPreviews")
struct TourPreviewsTests {
    /// Each picture sits beside a plain button, the positive control: VoiceOver should find the button and nothing
    /// else.
    private func onlyTheControlIsExposed(_ picture: some View) throws {
        let nodes = accessibilityNodes(of: VStack {
            picture
            Button(OnboardingSamples.welcomeCta) {}
        })
        try #require(!nodes.isEmpty, "the host exposed no accessibility tree")
        #expect(nodes.map(\.label) == [OnboardingSamples.welcomeCta])
    }

    @Test func theWordmarkIsHidden() throws {
        try onlyTheControlIsExposed(UsoolWordmark(PreviewSamples.openingWordmark, size: .compact))
    }

    @Test func theIntroPictureIsHidden() throws {
        try onlyTheControlIsExposed(
            TourIntroPreview(name: PreviewSamples.openingWordmark, tagline: OnboardingSamples.welcomeTitle)
        )
    }

    @Test func theContinuePictureIsHidden() throws {
        try onlyTheControlIsExposed(
            TourContinuePreview(kicker: OnboardingSamples.welcomeStartQuestion, title: OnboardingSamples.welcomeTitle,
                                progress: 0.27)
        )
    }

    @Test func thePathPictureIsHidden() throws {
        try onlyTheControlIsExposed(
            TourPathPreview(
                filters: ["a", "b"], selectedFilter: 1, stageNumber: "3", stageTitle: OnboardingSamples.welcomeTitle,
                stageProgress: 0.3, firstRow: OnboardingSamples.welcomeBody, firstDone: true,
                secondRow: OnboardingSamples.welcomeCta, essentialLabel: OnboardingSamples.welcomeWhatsThis
            )
        )
    }

    @Test func theTwoWordmarkSizesAreTheFramesOwn() {
        #expect(UsoolWordmark.Size.regular.logo == 28)
        #expect(UsoolWordmark.Size.compact.logo == 24)
        #expect(UsoolWordmark.Size.compact.style == .headline)
    }
}

// G3-26: the intro picture's gold rule between the name and the tagline (`TourBody.dc.html` line 41: 40 by 2,
// radius 1, `#AF934C`).
@MainActor
extension TourPreviewsTests {
    @Test func theIntroPictureDrawsTheGoldRuleUnderTheName() throws {
        let probe = try #require(PixelProbe(
            TourIntroPreview(name: PreviewSamples.openingWordmark, tagline: OnboardingSamples.welcomeTitle)
                .frame(width: 320)
        ))
        let gold = PixelProbe.RGB(UsoolColor.Brand.gold)
        // The logo is gold too, so only the rows below it count: padding, the 52 pt mark and a spacing.
        let firstRow = Int((UsoolSpace.scale[8] + TourIntroPreview.logoSize + UsoolSpace.scale[4]) * probe.scale)
        var rows = Set<Int>(), columns = Set<Int>()
        for row in firstRow..<probe.pixels.height {
            for column in 0..<probe.pixels.width where probe.color(column: column, row: row).distance(to: gold) <= 6 {
                rows.insert(row)
                columns.insert(column)
            }
        }
        let height = CGFloat(rows.count) / probe.scale, width = CGFloat(columns.count) / probe.scale
        #expect(abs(width - 40) <= 1 && abs(height - 2) <= 1, "gold below the mark: \(width) by \(height) pt")
    }
}
