import SwiftUI
import Testing
@testable import UsoolUI

/// `PixelSnapped` removes floating-point noise from a height and nothing else, and the coverage check still sees a
/// real gap.
@MainActor
@Suite("PixelSnapped")
struct PixelSnappedTests {
    /// The sum G2-44 found: 4027 pixels and five trillionths of one. `ImageRenderer` ceils it to 4028 rows.
    private static let noisy: CGFloat = 1342.3333333333335

    private func covered(_ view: some View) throws -> Bool {
        try #require(FrameCoverage.measure(view, device: .iPhoneSE, textSize: .standard)).isCovered
    }

    @Test func aHeightThatIsAWholePixelPlusNoiseHasAnEmptyRowBelowIt() throws {
        // Positive control: this is the defect, reproduced by a view of exactly that height.
        #expect(try !covered(Color.clear.frame(height: Self.noisy)))
    }

    @Test func snappingRemovesTheEmptyRow() throws {
        #expect(try covered(Color.clear.frame(height: Self.noisy).pixelSnapped()))
    }

    @Test func aRealFractionOfAPixelIsLeftAloneAndStillFailsTheCoverageCheck() throws {
        let scale = SnapshotSettings.scale
        #expect(PixelSnapped.snapped(1342.5, scale: scale) == 1342.5)
        #expect(PixelSnapped.snapped(1342 + 0.1, scale: scale) == 1342 + 0.1)
        #expect(PixelSnapped.snapped(Self.noisy, scale: scale) == 4027 / scale)
        // A view with a real fraction still has the empty row, snapped or not.
        #expect(try !covered(Color.clear.frame(height: 1342 + 0.1).pixelSnapped()))
    }
}
