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

    @Test func redactedRealLayoutAtAX5OnBothWidths() {
        assertSnapshot(
            of: loadingOverRealLayout(true), name: "skeleton_real_loading", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Accessibility and motion

    @Test func aSkeletonIsHiddenFromVoiceOverAndCannotBeTapped() {
        #expect(SkeletonBehaviour.hiddenFromVoiceOver)
        #expect(!SkeletonBehaviour.allowsHitTesting)
    }

    @Test func nothingMovesSoReduceMotionHasNothingToStop() {
        #expect(!SkeletonBehaviour.animates)
    }

    @Test func noRedactionOrHidingOnceLoaded() {
        #expect(SkeletonBehaviour.redaction(isLoading: true) == .placeholder)
        #expect(SkeletonBehaviour.redaction(isLoading: false).isEmpty)
        #expect(SkeletonBehaviour.isHidden(isLoading: true))
        #expect(!SkeletonBehaviour.isHidden(isLoading: false))
    }
}
