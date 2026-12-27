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

    @Test("at AX5 on 375 pt the readout fits the width and nothing is clipped: it is whole lines of text")
    func fitsAtAX5OnTheSmallPhone() {
        let width: CGFloat = 375 - 2 * 20
        let size = LayoutMeasure.size(of: readout, width: width, textSize: .accessibility5)
        #expect(size.width <= width + 0.5, "\(size)")
        // No fixed height anywhere in the readout: its height is its lines', so it is never cut.
        let again = LayoutMeasure.size(of: readout, width: width, textSize: .accessibility5)
        #expect(again == size)
        let whole = LayoutMeasure.size(of: dial(), width: width, textSize: .accessibility5)
        #expect(whole.height > QiblahDialGeometry.base + size.height, "dial \(whole) holds the readout \(size)")
    }
}
