import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("Skeleton")
struct SkeletonTests {
    private typealias Samples = PreviewSamples

    /// A real layout, as a screen would build it: a card with a title and a line of text.
    private func realLayout() -> some View {
        Card {
            UsoolText(verbatim: Samples.circleNearYouJumuah, style: .bodyS, weight: .bold)
            UsoolText(
                verbatim: NearYouList.detailText(
                    name: Samples.syntheticPartnerName,
                    time: Samples.syntheticJumuahTime(locale: SnapshotSettings.locale)
                ),
                style: .captionS, color: UsoolColor.Text.muted
            )
        }
    }

    private var variants: some View {
        VStack(spacing: 16) {
            Skeleton(.line)
            Skeleton(.card)
        }
        .padding(20)
    }

    private func loadingOverRealLayout(_ isLoading: Bool) -> some View {
        realLayout().skeleton(isLoading).padding(20)
    }

    // Snapshots

    @Test func lineAndCardAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "skeleton_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(of: variants, name: "skeleton_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func aRealLayoutRedactedWhileLoading() {
        assertSnapshot(of: loadingOverRealLayout(true), name: "skeleton_real_loading", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theSameLayoutShowsItsContentOnceLoaded() {
        assertSnapshot(of: loadingOverRealLayout(false), name: "skeleton_real_loaded", devices: [.iPhone17, .iPhoneSE])
    }

    // Accessibility and motion, read off the view

    @Test func whileLoadingTheViewIsHiddenFromVoiceOverRedactedAndIgnoresTaps() {
        let loading = ViewProbe(realLayout().skeleton(true))
        #expect(loading.attachments.contains { $0.isHidden == true })
        #expect(loading.modifierDescriptions.contains { $0.contains("allowsHitTesting: false") })
        #expect(loading.appliedRedactions.contains(.placeholder), "\(loading.appliedRedactions)")
    }

    @Test func onceLoadedNothingIsHiddenRedactedOrBlockedWhichIsTheControlForTheTestAbove() {
        let loaded = ViewProbe(realLayout().skeleton(false))
        #expect(!loaded.attachments.contains { $0.isHidden == true })
        #expect(loaded.attachments.contains { $0.isHidden == false })
        #expect(!loaded.modifierDescriptions.contains { $0.contains("allowsHitTesting: false") })
        #expect(!loaded.appliedRedactions.contains(.placeholder))
    }

    @Test func theLineAndCardVariantsAreSkeletonsToo() {
        for variant in Skeleton.Variant.allCases {
            let probe = ViewProbe(Skeleton(variant))
            #expect(probe.attachments.contains { $0.isHidden == true }, "\(variant)")
        }
    }

    @Test func nothingMovesSoReduceMotionHasNothingToStop() {
        #expect(!SkeletonBehaviour.animates)
        let probe = ViewProbe(realLayout().skeleton(true))
        #expect(probe.appearActions.isEmpty)
        #expect(probe.transitions.isEmpty)
    }

    @Test func redactedRealLayoutAtAX5OnBothWidths() {
        assertSnapshot(
            of: loadingOverRealLayout(true), name: "skeleton_real_loading", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

}
