import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// Josh's decision, 27 Dec: on the compass only what is drawn on the dial (the N, E, S, W letters) keeps a cap on the
/// text size. The readout (the degrees and "to the qiblah") scales fully. At accessibility sizes it does not fit
/// between the letters, so it moves under the dial.
@MainActor
@Suite("QiblahDial readout")
struct QiblahDialReadoutTests {
    private var readout: QiblahDialReadout { QiblahDialReadout(value: "145°", caption: "qiblah from north") }
    private let room = QiblahDialGeometry.centreTextWidth

    private func dial(_ status: QiblahDial.Status = .turning) -> QiblahDial {
        QiblahDial(
            status: status, roseDegrees: -200, bearingDegrees: PreviewSamples.qiblahBearing, turnDegrees: -145.4,
            statusText: PreviewSamples.qiblahStatusLeft145
        )
    }

    @Test func theReadoutGrowsPastXXXLarge() {
        let big = LayoutMeasure.size(of: readout, width: room, textSize: .xxxLarge)
        let ax5 = LayoutMeasure.size(of: readout, width: room, textSize: .accessibility5)
        #expect(ax5.height > big.height * 1.3, "xxxLarge \(big), AX5 \(ax5)")
    }

    @Test func inTheMiddleOfTheDialUpToXXXLargeAndBelowItFromAccessibilitySizes() {
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(!QiblahDial.readoutIsBelowDial(for: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            #expect(QiblahDial.readoutIsBelowDial(for: size), "\(size)")
        }
    }

    @Test func atXXXLargeTheReadoutFitsInsideTheLetters() {
        let size = LayoutMeasure.size(of: readout, width: room, textSize: .xxxLarge)
        #expect(size.width <= room + 0.5 && size.height <= room, "\(size) in a \(room) pt square")
    }

    /// The one VoiceOver element of the dial: it holds the pointer, the dial and (from AX1) the readout under it.
    private func dialNode(_ status: QiblahDial.Status = .turning, textSize: SnapshotTextSize) throws
        -> AccessibilityNode {
        let nodes = accessibilityNodes(of: dial(status).padding(20), textSize: textSize)
        return try #require(nodes.first { $0.label?.hasPrefix("Compass") == true })
    }

    /// What sits above the readout in the element's frame: the pointer, the gap, the dial and the space under it, then
    /// the gap before the readout. (The frame starts at the pointer: the space above it is padding, not content.)
    private var heightAboveTheReadout: CGFloat {
        QiblahDialGeometry.pointerHeight + UsoolSpace.scale[3] + QiblahDial.diameter(forWidth: 335)
            + UsoolSpace.scale[1] + UsoolSpace.scale[9]
    }

    @Test("at AX5 on 375 pt the readout is laid out whole: its laid-out height is its natural height")
    func fitsAtAX5OnTheSmallPhone() throws {
        let width: CGFloat = 375 - 2 * 20
        let natural = LayoutMeasure.size(of: readout, width: width, textSize: .accessibility5)
        #expect(natural.width <= width + 0.5, "\(natural)")
        // The element's frame is the group, so the readout's laid-out height is what is left under the dial.
        let node = try dialNode(textSize: .ax5)
        let laidOut = node.frame.height - heightAboveTheReadout
        #expect(abs(laidOut - natural.height) <= 1, "laid out \(laidOut), natural \(natural.height)")
    }

    @Test("from AX1 the one element covers the readout under the dial, so no visible text is outside an element")
    func theElementCoversTheReadoutFromAX1() throws {
        for size in [SnapshotTextSize.ax3, .ax5] {
            let natural = LayoutMeasure.size(of: readout, width: 335, textSize: size.dynamicType)
            let node = try dialNode(textSize: size)
            #expect(
                node.frame.height >= heightAboveTheReadout + natural.height - 1,
                "\(size): element \(node.frame.height), needs \(heightAboveTheReadout + natural.height)"
            )
        }
    }

    @Test("up to xxxLarge the readout is inside the dial, so the element is the dial and the pointer only")
    func theElementIsTheDialWhenTheReadoutIsInside() throws {
        let node = try dialNode(textSize: .xxxLarge)
        #expect(node.frame.height < heightAboveTheReadout, "\(node.frame)")
    }
}
