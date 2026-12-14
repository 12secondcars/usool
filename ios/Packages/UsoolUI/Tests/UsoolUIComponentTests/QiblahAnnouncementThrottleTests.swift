import Foundation
import Testing
@testable import UsoolUI

@MainActor
@Suite("QiblahAnnouncementThrottle")
struct QiblahAnnouncementThrottleTests {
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
