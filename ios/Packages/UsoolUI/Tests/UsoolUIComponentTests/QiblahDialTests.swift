import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("QiblahDial")
struct QiblahDialTests {
    private typealias Samples = PreviewSamples

    /// Compass off: the rose rests at 0 and shows the bearing.
    private var off: QiblahDial {
        QiblahDial(
            status: .off, roseDegrees: 0, bearingDegrees: Samples.qiblahBearing, statusText: Samples.qiblahStatusOff
        )
    }

    /// Heading 0: the user faces north, the Kaʿbah is 54.6° to the right.
    private var turnRight: QiblahDial {
        QiblahDial(
            status: .turning, roseDegrees: 0, bearingDegrees: Samples.qiblahBearing, turnDegrees: 54.6,
            statusText: Samples.qiblahStatusRight55
        )
    }

    /// Heading 200: the rose has turned -200 (an unwrapped angle), the Kaʿbah is 145° to the left.
    private var turnLeft: QiblahDial {
        QiblahDial(
            status: .turning, roseDegrees: -200, bearingDegrees: Samples.qiblahBearing, turnDegrees: -145.4,
            statusText: Samples.qiblahStatusLeft145
        )
    }

    /// Heading 54.6: the user faces the qiblah.
    private var aligned: QiblahDial {
        QiblahDial(
            status: .aligned, roseDegrees: -54.6, bearingDegrees: Samples.qiblahBearing, turnDegrees: 0,
            statusText: Samples.qiblahStatusAligned
        )
    }

    private func framed(_ dial: QiblahDial) -> some View { dial.padding(20) }

    private let locale = Locale(identifier: "en_CA")

    @Test func compassOffAtDefaultAndAX3() {
        assertSnapshot(of: framed(off), name: "qiblahdial_off", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func turnRightAtDefaultAndAX3() {
        assertSnapshot(of: framed(turnRight), name: "qiblahdial_right", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func turnLeftWithTheRoseTurnedAtDefaultAndAX3() {
        assertSnapshot(of: framed(turnLeft), name: "qiblahdial_left", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func alignedAtDefaultAndAX3() {
        assertSnapshot(of: framed(aligned), name: "qiblahdial_aligned", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5() {
        assertSnapshot(
            of: framed(turnLeft), name: "qiblahdial_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func offAndAlignedAtAX5() {
        assertSnapshot(
            of: framed(off), name: "qiblahdial_off_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: framed(aligned), name: "qiblahdial_aligned_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // MARK: What the view draws

    private func pixels(_ dial: QiblahDial) -> SnapshotPixels? {
        SnapshotRenderer.render(framed(dial), device: .iPhone17).flatMap { SnapshotPixels(pngData: $0) }
    }

    private func turning(rose: Double) -> QiblahDial {
        QiblahDial(
            status: .turning, roseDegrees: rose, bearingDegrees: Samples.qiblahBearing, turnDegrees: 12,
            statusText: Samples.qiblahStatusRight12
        )
    }

    @Test("G2-10 the rose is turned by the angle it is given; a full turn on draws the same")
    func roseFollowsTheAngle() throws {
        let rest = try #require(pixels(turning(rose: 0)))
        let turned = try #require(pixels(turning(rose: -54.6)))
        let aFullTurnOn = try #require(pixels(turning(rose: 305.4)))
        #expect(rest.differingShare(from: turned) > 0.005)
        #expect(turned.differingShare(from: aFullTurnOn) < 0.001)
    }

    /// Every value of `type` anywhere under `root`, modifier values included (which `ViewReflection.values` skips).
    private func deepValues<T>(of type: T.Type, in root: Any) -> [T] {
        var found: [T] = []
        func visit(_ value: Any, _ depth: Int) {
            guard depth < 40 else { return }
            if let match = value as? T { found.append(match) }
            for child in Mirror(reflecting: value).children { visit(child.value, depth + 1) }
        }
        ViewReflection.walk(root, hidden: false) { node, _ in visit(node, 0) }
        return found
    }

    @Test("G2-30 the status pill is a rounded rectangle with the frame's 26 pt radius, not a capsule")
    func pillShape() {
        let corners = deepValues(of: RoundedRectangle.self, in: turnRight)
        #expect(corners.contains { $0.cornerSize.width == 26 })
        #expect(deepValues(of: Capsule.self, in: turnRight).isEmpty)
    }

    // MARK: Aligned feedback

    @Test("G2-10 the haptic fires on entering aligned, not while staying and not on leaving")
    func hapticOnEntryOnly() {
        #expect(QiblahDial.entersAligned(from: .turning, to: .aligned))
        #expect(QiblahDial.entersAligned(from: .off, to: .aligned))
        #expect(!QiblahDial.entersAligned(from: .aligned, to: .aligned))
        #expect(!QiblahDial.entersAligned(from: .aligned, to: .turning))
        #expect(!QiblahDial.entersAligned(from: .turning, to: .turning))
        #expect(!QiblahDial.entersAligned(from: .aligned, to: .off))
    }

    // MARK: Text

    @Test("G2-10 the centre shows the bearing when off, the degrees to turn when turning, 0 when aligned")
    func centreText() {
        let locale = Locale(identifier: "en_CA")
        #expect(off.centerValue(locale: locale) == "55°")
        #expect(turnRight.centerValue(locale: locale) == "55°")
        #expect(turnLeft.centerValue(locale: locale) == "145°")
        #expect(aligned.centerValue(locale: locale) == "0°")
        #expect(off.centerCaption == "qiblah from north")
        #expect(turnRight.centerCaption == "to the qiblah")
        #expect(aligned.centerCaption == "on the qiblah")
    }

    @Test("G2-30 a bearing that rounds to 360 shows and says 0 in the centre and the sentence")
    func bearingRoundingUp() {
        let locale = Locale(identifier: "en_CA")
        let wrapped = QiblahDial(
            status: .off, roseDegrees: 0, bearingDegrees: 359.96, statusText: Samples.qiblahStatusOff
        )
        #expect(wrapped.centerValue(locale: locale) == "0°")
        #expect(wrapped.labelText(locale: locale).hasPrefix("Compass. The qiblah is 0.0 degrees from north."))
    }

    @Test("A11Y-3 the dial is one element: bearing to one decimal and the status in words")
    func accessibilityLabel() {
        let locale = Locale(identifier: "en_CA")
        #expect(
            turnRight.labelText(locale: locale)
                == "Compass. The qiblah is 54.6 degrees from north. Turn right 55°"
        )
        #expect(
            aligned.labelText(locale: locale)
                == "Compass. The qiblah is 54.6 degrees from north. You're facing the qiblah"
        )
        #expect(off.labelText(locale: locale) == "Compass. The qiblah is 54.6 degrees from north. Compass is off.")
    }

    @Test("A11Y-6 colour is never the only signal: aligned says so in words and changes the ring width")
    func alignedIsNotOnlyColour() {
        #expect(aligned.statusString(locale: locale) == "You're facing the qiblah")
        #expect(aligned.ringWidth > turnRight.ringWidth)
        #expect(aligned.centerCaption != turnRight.centerCaption)
    }

    @Test("A11Y-6 the status pill text keeps 4.5:1 on every pill fill")
    func pillContrast() {
        for status in [QiblahDial.Status.off, .turning, .aligned] {
            #expect(Contrast.ratio(QiblahDial.pillTextColor(status), QiblahDial.pillFill(status)) >= 4.5)
        }
    }

    // MARK: Geometry

    @Test("G2-10 the dial is 300 pt and shrinks to fit a narrow width, never grows")
    func diameter() {
        #expect(QiblahDial.diameter(forWidth: 402) == 300)
        #expect(QiblahDial.diameter(forWidth: 335) == 300)
        #expect(QiblahDial.diameter(forWidth: 280) == 280)
    }
}
