import SwiftUI
import Testing
@testable import UsoolUI

/// The rose turns by its own drawing, so the turn animates only if SwiftUI can interpolate the angle: `animatableData`
/// must be the rotation, both ways. If it were dropped or pointed at another property the rose would jump to its new
/// angle (or not move) and the snapshot of one frame could not tell (G2-75).
@MainActor
@Suite("QiblahRose sweep")
struct QiblahRoseSweepTests {
    @Test(arguments: [0.0, -54.6, -200, 90, 359.5])
    func animatableDataIsTheRotationAndRoundTrips(rotation: Double) {
        var rose = QiblahRose(bearingDegrees: PreviewSamples.qiblahBearing, scale: 1, rotationDegrees: rotation)
        #expect(rose.animatableData == rotation)
        rose.animatableData = rotation + 37.5
        #expect(rose.rotationDegrees == rotation + 37.5)
        #expect(rose.animatableData == rotation + 37.5)
    }
}
