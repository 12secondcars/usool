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
