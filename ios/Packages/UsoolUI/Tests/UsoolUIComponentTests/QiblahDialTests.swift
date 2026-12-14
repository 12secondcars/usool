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

    @Test("G2-10 the rose is turned by the angle it is given: a different angle draws differently, a full turn more or less does not")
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

    // MARK: Announcements

    private let start = Date(timeIntervalSince1970: 1_795_996_800)

    /// One reading, `seconds` after the start; the throttle's answer.
    private func ask(
        _ throttle: inout QiblahAnnouncementThrottle, _ status: QiblahDial.Status, _ turn: Double,
        at seconds: Double = 0
    ) -> Bool {
        throttle.shouldAnnounce(status: status, turnDegrees: turn, at: start.addingTimeInterval(seconds))
    }

    @Test("A11Y-4 the first live reading is announced; a compass that is off announces nothing")
    func throttleFirstReading() {
        var throttle = QiblahAnnouncementThrottle()
        let whileOff = ask(&throttle, .off, 0)
        let first = ask(&throttle, .turning, 55)
        #expect(!whileOff)
        #expect(first)
    }

    @Test("A11Y-4 at most one announcement every 2 seconds")
    func throttleInterval() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 55)
        let tooSoon = ask(&throttle, .turning, 20, at: 1.9)
        let afterTwo = ask(&throttle, .turning, 20, at: 2)
        #expect(!tooSoon)
        #expect(afterTwo)
    }

    @Test("A11Y-4 and only when the turn has changed by 5 degrees or more since the last one spoken")
    func throttleChange() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 55)
        let small = ask(&throttle, .turning, 51, at: 5)
        // Measured from the last announcement (55), not from the last sample (51).
        let fiveAway = ask(&throttle, .turning, 50, at: 6)
        let smallAgain = ask(&throttle, .turning, 54, at: 9)
        #expect(!small)
        #expect(fiveAway)
        #expect(!smallAgain)
    }

    @Test("A11Y-4 the change is measured the short way round: +179 to -179 is 2 degrees")
    func throttleChangeAcrossBehind() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 179)
        let behind = ask(&throttle, .turning, -179, at: 10)
        #expect(!behind)
    }

    @Test("A11Y-4 a single entry into aligned after a quiet period is announced at once")
    func throttleAlignmentAfterQuiet() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 8)
        let entered = ask(&throttle, .aligned, 3, at: 10)
        // Staying aligned while the heading wobbles is silent.
        let wobble = ask(&throttle, .aligned, -4, at: 30)
        let left = ask(&throttle, .turning, 6, at: 60)
        #expect(entered)
        #expect(!wobble)
        #expect(left)
    }

    @Test("A11Y-4 a change into or out of aligned skips the 5 degree rule but not the 2 second spacing")
    func throttleAlignmentKeepsTheSpacing() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 8)
        let tooSoon = ask(&throttle, .aligned, 3, at: 0.2)
        let held = throttle.heldDelay(at: start.addingTimeInterval(0.2))
        let afterTwo = ask(&throttle, .aligned, 3, at: 2)
        #expect(!tooSoon)
        #expect(held != nil && abs((held ?? 0) - 1.8) < 0.0001)
        #expect(afterTwo)
    }

    @Test("A11Y-4 the spacing is measured from the last announcement spoken, not from the last reading")
    func throttleSpacingFromTheLastSpoken() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 8)
        let entered = ask(&throttle, .aligned, 3, at: 2)
        let tooSoon = ask(&throttle, .turning, 8, at: 3.9)
        let onTime = ask(&throttle, .turning, 8, at: 4)
        #expect(entered)
        #expect(!tooSoon)
        #expect(onTime)
    }

    @Test("A11Y-4 aligned and turning swapping every 0.25 s for 4 s gives 2 announcements, then the last state")
    func throttleEdgeJitter() {
        var throttle = QiblahAnnouncementThrottle()
        var spoken: [QiblahDial.Status] = []
        var lastStatus = QiblahDial.Status.off
        for step in 0...16 {
            lastStatus = step.isMultiple(of: 2) ? .turning : .aligned
            let turn = lastStatus == .turning ? 8.0 : 3.0
            if ask(&throttle, lastStatus, turn, at: Double(step) * 0.25) { spoken.append(lastStatus) }
        }
        #expect(spoken.count <= 2)
        // No new reading comes; the view waits out the remainder and asks again with the same reading.
        let end = start.addingTimeInterval(4)
        let wait = throttle.heldDelay(at: end)
        #expect(wait != nil)
        let final = throttle.shouldAnnounce(status: lastStatus, turnDegrees: 8, at: end.addingTimeInterval(wait ?? 0))
        if final { spoken.append(lastStatus) }
        #expect(spoken.last == lastStatus)
        #expect(throttle.heldDelay(at: end.addingTimeInterval(wait ?? 0)) == nil)
    }

    @Test("A11Y-4 a held change that reverts before it is spoken is dropped, so nothing is said twice")
    func throttleRevertedChangeIsDropped() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 8)
        _ = ask(&throttle, .aligned, 3, at: 0.5)
        #expect(throttle.heldDelay(at: start.addingTimeInterval(0.5)) != nil)
        let back = ask(&throttle, .turning, 8, at: 1)
        #expect(!back)
        #expect(throttle.heldDelay(at: start.addingTimeInterval(1)) == nil)
    }

    @Test("A11Y-4 nothing is held when nothing is waiting, and turning the compass off drops a held change")
    func throttleNothingHeld() {
        var throttle = QiblahAnnouncementThrottle()
        #expect(throttle.heldDelay(at: start) == nil)
        _ = ask(&throttle, .turning, 8)
        #expect(throttle.heldDelay(at: start.addingTimeInterval(0.1)) == nil)
        _ = ask(&throttle, .aligned, 3, at: 0.5)
        _ = ask(&throttle, .off, 0, at: 0.6)
        #expect(throttle.heldDelay(at: start.addingTimeInterval(0.6)) == nil)
    }

    @Test("A11Y-4 turning the compass off forgets the last reading, so the next one is announced")
    func throttleResets() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 55)
        _ = ask(&throttle, .off, 0, at: 1)
        let next = ask(&throttle, .turning, 55, at: 1.1)
        #expect(next)
    }
}
