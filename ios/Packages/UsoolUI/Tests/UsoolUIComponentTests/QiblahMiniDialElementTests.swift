import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77, finding 3. The audit judged the mini dial's 'N' as an element 61 by 61 pt, so it sampled the needle, the ring
/// and the card around the letter as its background (the catalog page, XCUITest tree: StaticText 'N' 61.4 by 61.4 at
/// 54.6 degrees, 9 by 15.3 after the fix). The dial's children had become one element named 'N' whose frame took in
/// the needle drawing, and `rotationEffect` turns that drawing's frame into the turned square (44 pt grows to 61 pt at
/// 54.6 degrees). Two things are pinned here: a combining parent never sees the dial larger than its 44 pt box
/// whatever the bearing, and the drawing's ring and needle are hidden so the letter is left as the element.
@MainActor
@Suite("QiblahMiniDial elements")
struct QiblahMiniDialElementTests {
    private let side = QiblahMiniDialGeometry.size

    @Test(arguments: [0.0, 54.6, 90, 295.2])
    func aCombiningParentNeverSeesTheDialLargerThanItsBox(bearing: Double) throws {
        let dial = QiblahMiniDialDrawing(bearingDegrees: bearing).padding(20).accessibilityElement(children: .combine)
        let node = try #require(accessibilityNodes(of: dial).first)
        #expect(node.label == "N")
        #expect(node.frame.width <= side + 1 && node.frame.height <= side + 1, "bearing \(bearing): \(node.frame)")
    }

    @Test func theRingAndNeedleAreNotElementsAndTheLetterIsTheOnlyOne() throws {
        let dial = QiblahMiniDialDrawing(bearingDegrees: 54.6).padding(20).accessibilityElement(children: .contain)
        let nodes = accessibilityNodes(of: dial)
        #expect(nodes.map(\.label) == ["N"])
        let letter = LayoutMeasure.size(
            of: Text(verbatim: "N").font(UsoolFont.font(.micro)).dynamicTypeSize(...DynamicTypeSize.large), width: nil
        )
        let frame = try #require(nodes.first).frame
        #expect(abs(frame.width - letter.width) <= 1 && abs(frame.height - letter.height) <= 1, "\(frame)")
    }
}
