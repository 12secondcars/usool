import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// `PixelSnapped` makes a height a whole number of device pixels (noise is removed, a real fraction is rounded up),
/// and the coverage check still sees a real band. `SnapshotRenderer` applies it to every snapshot in the kit; the
/// controls below render with `ImageRenderer` directly, so they see the defect the renderer now hides.
@MainActor
@Suite("PixelSnapped")
struct PixelSnappedTests {
    /// The sum G2-44 found: 4027 pixels and five trillionths of one. `ImageRenderer` ceils it to 4028 rows.
    private static let noisy: CGFloat = 1342.3333333333335

    /// The kit's renderer, which snaps.
    private func covered(_ view: some View) throws -> Bool {
        try #require(FrameCoverage.measure(view, device: .iPhoneSE, textSize: .standard)).isCovered
    }

    /// `ImageRenderer` as the snapshots set it up, without `PixelSnapped`.
    private func coveredWithoutSnapping(_ view: some View) throws -> Bool {
        let width = SnapshotDevice.iPhoneSE.width
        let renderer = ImageRenderer(content: view.frame(width: width).background(UsoolColor.Surface.canvas))
        renderer.scale = SnapshotSettings.scale
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)
        renderer.isOpaque = false
        let png = try #require(renderer.uiImage?.pngData())
        return FrameCoverage(try #require(SnapshotPixels(pngData: png))).isCovered
    }

    @Test func aHeightThatIsAWholePixelPlusNoiseHasAnEmptyRowBelowIt() throws {
        // Positive control: this is the defect, reproduced by a view of exactly that height, rendered without snapping.
        #expect(try !coveredWithoutSnapping(Color.clear.frame(height: Self.noisy)))
    }

    @Test func theKitsRendererRemovesTheEmptyRowFromAnyView() throws {
        #expect(try covered(Color.clear.frame(height: Self.noisy)))
        // And the snapping view on its own, without the renderer's, does the same.
        #expect(try coveredWithoutSnapping(Color.clear.frame(height: Self.noisy).pixelSnapped()))
    }

    @Test func aRealFractionRoundsUpNeverDownNeverByAPixelOrMore() throws {
        let scale = SnapshotSettings.scale
        #expect(PixelSnapped.snapped(1342 + 0.1, scale: scale) == 4027 / scale)
        #expect(PixelSnapped.snapped(Self.noisy, scale: scale) == 4027 / scale)
        #expect(PixelSnapped.snapped(1342.5, scale: scale) == 4028 / scale)
        // Whatever the height: never below it by more than the noise, and less than one pixel above it.
        for step in 0..<300 {
            let height = 1342 + CGFloat(step) * 0.0137
            let snapped = PixelSnapped.snapped(height, scale: scale)
            #expect(snapped * scale >= height * scale - PixelSnapped.noise, "\(height) became \(snapped)")
            #expect(snapped * scale - height * scale < 1, "\(height) became \(snapped)")
            let pixels = snapped * scale
            #expect(abs(pixels - pixels.rounded()) < PixelSnapped.noise, "\(snapped) is whole pixels")
        }
    }

    @Test func aRealFractionIsCoveredThroughTheKitsRendererAndNotWithoutIt() throws {
        // Positive control: without snapping, 1342.1 pt (4026.3 pixels) leaves the last picture row uncovered.
        #expect(try !coveredWithoutSnapping(Color.clear.frame(height: 1342 + 0.1)))
        #expect(try covered(Color.clear.frame(height: 1342 + 0.1)))
    }

    /// A band that is not a pixel of rounding is still reported: "lock" and "about" together at AX3 are 857 pt tall,
    /// and the renderer leaves a band at the top and the bottom of an image that tall (9 device pixels and 8 on
    /// 17 Dec 2026). Snapping must not hide it, or the settings list would not need its three parts.
    @Test func aRealBandIsStillReportedThroughTheKitsRenderer() throws {
        let ids = ["lock", "about"]
        let list = SettingsList(sections: SettingsList.sampleSections.filter { ids.contains($0.id) })
            .environment(\.settingsStaticSwitch, true)
            .padding(UsoolSpace.scale[10])
        let coverage = try #require(FrameCoverage.measure(list, device: .iPhone17, textSize: .ax3))
        #expect(!coverage.isCovered, "\(coverage.description)")
        #expect(coverage.uncoveredTopRows > 1 && coverage.uncoveredBottomRows > 1, "\(coverage.description)")
    }
}
