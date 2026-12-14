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

    // MARK: Rotation: the view must not undo the short way

    @Test("G2-10 the rose is turned by exactly the angle it is given, with no wrap to 0...360")
    func roseAngleIsPassedThrough() {
        for degrees in [-725.0, -360, -200, -0.5, 0, 12.25, 359.9, 360, 725] {
            #expect(QiblahDial.rotation(forRose: degrees) == .degrees(degrees))
        }
    }

    @Test("G2-10 heading 350 to 10 turns the rose 20 degrees, not 340 (the caller's unwrapped angle is kept)")
    func sweepAcrossNorthIsTheShortWay() {
        // Domain: heading 350 -> 10 is +20, so the rose goes from -350 to -370 (it turns 20 anticlockwise).
        #expect(QiblahDial.sweep(from: -350, to: -370) == -20)
        #expect(abs(QiblahDial.sweep(from: -350, to: -370)) < 180)
        // And the other way, heading 10 -> 350: rose -370 -> -350.
        #expect(QiblahDial.sweep(from: -370, to: -350) == 20)
    }

    @Test("G2-10 the rose animates with the dial token, or not at all with Reduce Motion")
    func reduceMotionChoice() {
        #expect(QiblahDial.animation(reduceMotion: true) == nil)
        #expect(QiblahDial.animation(reduceMotion: false) == .easeOut(duration: UsoolMotion.dial))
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
        #expect(aligned.statusText == "You're facing the qiblah")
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

    @Test("A11Y-4 entering or leaving aligned is announced at once, whatever the interval")
    func throttleAlignment() {
        var throttle = QiblahAnnouncementThrottle()
        _ = ask(&throttle, .turning, 8)
        let entered = ask(&throttle, .aligned, 3, at: 0.2)
        // Staying aligned while the heading wobbles is silent.
        let wobble = ask(&throttle, .aligned, -4, at: 30)
        let left = ask(&throttle, .turning, 6, at: 30.1)
        #expect(entered)
        #expect(!wobble)
        #expect(left)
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
