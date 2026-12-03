import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("KeyPoints")
struct KeyPointsTests {
    private let points = [
        "The first point in a sentence.",
        "A second point.",
        "A third point that is long enough to wrap onto a second line.",
    ]

    @Test func threePointsAtDefaultAndAX3() {
        assertSnapshot(of: KeyPoints(points).padding(20), name: "keypoints_three")
    }

    @Test func wrapsWithoutClippingAtAX5() {
        assertSnapshot(of: KeyPoints(points).padding(20), name: "keypoints_three", sizes: [.ax5])
    }

    @Test func kickerReadsKeyPoints() {
        #expect(KeyPoints.title == "Key points")
    }

    @Test func kickerMeetsContrastOnTheGreenTint() {
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.greenTint) >= 4.5)
    }
}
