import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// `PixelSnapped` removes floating-point noise from a height and nothing else, and the coverage check still sees a
/// real gap. `SnapshotRenderer` applies it to every snapshot in the kit; the control below renders with
/// `ImageRenderer` directly, so it sees the defect the renderer now hides.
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

    @Test func aRealFractionOfAPixelIsLeftAloneAndStillFailsTheCoverageCheck() throws {
        let scale = SnapshotSettings.scale
        #expect(PixelSnapped.snapped(1342.5, scale: scale) == 1342.5)
        #expect(PixelSnapped.snapped(1342 + 0.1, scale: scale) == 1342 + 0.1)
        #expect(PixelSnapped.snapped(Self.noisy, scale: scale) == 4027 / scale)
        // A view with a real fraction still has the empty row, through the kit's renderer too.
        #expect(try !covered(Color.clear.frame(height: 1342 + 0.1)))
    }
}
