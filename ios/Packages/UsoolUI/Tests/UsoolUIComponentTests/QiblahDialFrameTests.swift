import SwiftUI
import Testing
@testable import UsoolUI

/// The dial stays inside the width it is given. The rose used to be a 300 pt square turned about its centre; turned
/// 54.6 degrees its bounding box was 418 pt wide, and the catalog's section took that box, so it reached past a 402 pt
/// screen. The rose now turns by its own drawing (a `Canvas` and letters inside a fixed frame), so its frame never
/// grows with the angle; this pins that at several angles (G2-75).
@MainActor
@Suite("QiblahDial frame")
struct QiblahDialFrameTests {
    @Test(arguments: [CGFloat(375), CGFloat(402)], [0.0, -54.6, -200, -45, 90])
    func theAccessibilityFrameStaysInsideTheScreen(width: CGFloat, rose: Double) throws {
        let dial = QiblahDial(
            status: .aligned, roseDegrees: rose, bearingDegrees: PreviewSamples.qiblahBearing, turnDegrees: 0,
            statusText: PreviewSamples.qiblahStatusAligned
        )
        .padding(20)
        let nodes = accessibilityNodes(of: dial, width: width)
        let node = try #require(nodes.first { $0.label?.hasPrefix("Compass") == true })
        #expect(node.frame.minX >= 0, "\(node.frame)")
        #expect(node.frame.maxX <= width, "\(node.frame)")
    }
}
