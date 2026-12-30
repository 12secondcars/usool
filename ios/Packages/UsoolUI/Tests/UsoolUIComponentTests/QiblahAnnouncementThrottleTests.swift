import Foundation
import Testing
@testable import UsoolUI

/// What the view does with the decisions: a reading is decided on arrival; a hold sets a timer that decides the
/// current reading again when it is due; a quiet or a spoken decision clears the timer. `now` is read once per
/// reading and once per timer.
private struct ViewSimulation {
    struct Spoken: Equatable {
        let status: QiblahDial.Status
        let turn: Double
        let time: Double
    }

    var throttle = QiblahAnnouncementThrottle()
    var spoken: [Spoken] = []
    private var timerDue: Double?
    private var latest: (status: QiblahDial.Status, turn: Double)?
    private let start: Date

    init(start: Date) { self.start = start }

    private mutating func apply(_ decision: QiblahAnnouncementThrottle.Decision, at seconds: Double) {
        guard let latest else { return }
        switch decision {
        case .speak:
            spoken.append(Spoken(status: latest.status, turn: latest.turn, time: seconds))
            timerDue = nil
        case .hold(let delay):
            timerDue = seconds + delay
        case .quiet:
            timerDue = nil
        }
    }

    private mutating func fireTimerIfDue(by seconds: Double) {
        guard let due = timerDue, due <= seconds, let latest else { return }
        timerDue = nil
        let decision = throttle.decide(
            status: latest.status, turnDegrees: latest.turn, at: start.addingTimeInterval(due)
        )
        apply(decision, at: due)
    }

    mutating func reading(_ status: QiblahDial.Status, _ turn: Double, at seconds: Double) {
        fireTimerIfDue(by: seconds)
        latest = (status, turn)
        let decision = throttle.decide(status: status, turnDegrees: turn, at: start.addingTimeInterval(seconds))
        apply(decision, at: seconds)
    }

    /// No more readings: the timer, if one is waiting, runs out.
    mutating func finish() {
        fireTimerIfDue(by: .infinity)
    }
}

@MainActor
@Suite("QiblahAnnouncementThrottle")
struct QiblahAnnouncementThrottleTests {
    private let start = Date(timeIntervalSince1970: 1_795_996_800)

    /// One reading, `seconds` after the start; the throttle's decision.
    private func decide(
        _ throttle: inout QiblahAnnouncementThrottle, _ status: QiblahDial.Status, _ turn: Double,
        at seconds: Double = 0
    ) -> QiblahAnnouncementThrottle.Decision {
        throttle.decide(status: status, turnDegrees: turn, at: start.addingTimeInterval(seconds))
    }

    private func speaks(
        _ throttle: inout QiblahAnnouncementThrottle, _ status: QiblahDial.Status, _ turn: Double,
        at seconds: Double = 0
    ) -> Bool {
        decide(&throttle, status, turn, at: seconds) == .speak
    }

    @Test("A11Y-4 the first live reading is announced; a compass that is off announces nothing")
    func throttleFirstReading() {
        var throttle = QiblahAnnouncementThrottle()
        let whileOff = decide(&throttle, .off, 0)
        let first = decide(&throttle, .turning, 55)
        #expect(whileOff == .quiet)
        #expect(first == .speak)
    }

    @Test("A11Y-4 at most one announcement every 2 seconds")
    func throttleInterval() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 55)
        let tooSoon = decide(&throttle, .turning, 20, at: 1.9)
        let afterTwo = decide(&throttle, .turning, 20, at: 2)
        #expect(tooSoon != .speak)
        #expect(afterTwo == .speak)
    }

    @Test("A11Y-4 a turn change of 5 degrees or more that comes inside the 2 seconds is held, not dropped")
    func throttleHoldsALargeChange() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 50)
        let tooSoon = decide(&throttle, .turning, 10, at: 1)
        #expect(tooSoon == .hold(after: 1))
        let later = decide(&throttle, .turning, 10, at: 2)
        #expect(later == .speak)
    }

    @Test("A11Y-4 turning 50 at 0 s, then 10 at 1 s and nothing more: 10 is spoken at 2 s, not left stale")
    func throttleSpeaksTheHeldReading() {
        var view = ViewSimulation(start: start)
        view.reading(.turning, 50, at: 0)
        view.reading(.turning, 10, at: 1)
        view.finish()
        #expect(view.spoken == [
            .init(status: .turning, turn: 50, time: 0),
            .init(status: .turning, turn: 10, time: 2),
        ])
    }

    @Test("A11Y-4 control: the simulation says nothing at 2 s when the change is under 5 degrees")
    func throttleSimulationControl() {
        var view = ViewSimulation(start: start)
        view.reading(.turning, 50, at: 0)
        view.reading(.turning, 47, at: 1)
        view.finish()
        #expect(view.spoken == [.init(status: .turning, turn: 50, time: 0)])
    }

    @Test("A11Y-4 and only when the turn has changed by 5 degrees or more since the last one spoken")
    func throttleChange() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 55)
        let small = decide(&throttle, .turning, 51, at: 5)
        // Measured from the last announcement (55), not from the last sample (51).
        let fiveAway = decide(&throttle, .turning, 50, at: 6)
        let smallAgain = decide(&throttle, .turning, 54, at: 9)
        #expect(small == .quiet)
        #expect(fiveAway == .speak)
        #expect(smallAgain == .quiet)
    }

    @Test("A11Y-4 the change is measured the short way round: +179 to -179 is 2 degrees")
    func throttleChangeAcrossBehind() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 179)
        let behind = decide(&throttle, .turning, -179, at: 10)
        #expect(behind == .quiet)
    }

    @Test("A11Y-4 a single entry into aligned after a quiet period is announced at once")
    func throttleAlignmentAfterQuiet() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 8)
        let entered = decide(&throttle, .aligned, 3, at: 10)
        // Staying aligned while the heading wobbles is silent.
        let wobble = decide(&throttle, .aligned, -4, at: 30)
        let left = decide(&throttle, .turning, 6, at: 60)
        #expect(entered == .speak)
        #expect(wobble == .quiet)
        #expect(left == .speak)
    }

    @Test("A11Y-4 a change into or out of aligned skips the 5 degree rule but not the 2 second spacing")
    func throttleAlignmentKeepsTheSpacing() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 8)
        let tooSoon = decide(&throttle, .aligned, 3, at: 0.2)
        let afterTwo = decide(&throttle, .aligned, 3, at: 2)
        guard case .hold(let delay) = tooSoon else {
            Issue.record("expected a hold, got \(tooSoon)")
            return
        }
        #expect(abs(delay - 1.8) < 0.0001)
        #expect(afterTwo == .speak)
    }

    @Test("A11Y-4 the spacing is measured from the last announcement spoken, not from the last reading")
    func throttleSpacingFromTheLastSpoken() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 8)
        let entered = decide(&throttle, .aligned, 3, at: 2)
        let tooSoon = decide(&throttle, .turning, 8, at: 3.9)
        let onTime = decide(&throttle, .turning, 8, at: 4)
        #expect(entered == .speak)
        #expect(tooSoon != .speak)
        #expect(onTime == .speak)
    }

    @Test("A11Y-4 aligned and turning swapping every 0.25 s for 4 s: 2 announcements, 2 s apart, the last is final")
    func throttleEdgeJitter() {
        var view = ViewSimulation(start: start)
        var finalStatus = QiblahDial.Status.off
        for step in 0..<16 {
            finalStatus = step.isMultiple(of: 2) ? .turning : .aligned
            view.reading(finalStatus, finalStatus == .turning ? 8 : 3, at: Double(step) * 0.25)
        }
        view.finish()
        #expect(view.spoken.count == 2, "\(view.spoken)")
        let gaps = zip(view.spoken, view.spoken.dropFirst()).map { $1.time - $0.time }
        #expect(gaps.allSatisfy { $0 >= QiblahAnnouncementThrottle.minimumInterval }, "\(gaps)")
        #expect(view.spoken.last?.status == finalStatus)
    }

    @Test("A11Y-4 a held change that reverts before it is spoken is dropped, so nothing is said twice")
    func throttleRevertedChangeIsDropped() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 8)
        let held = decide(&throttle, .aligned, 3, at: 0.5)
        #expect(held == .hold(after: 1.5))
        let back = decide(&throttle, .turning, 8, at: 1)
        #expect(back == .quiet)
    }

    @Test("A11Y-4 nothing is held while the compass is off, and turning it off drops a held change")
    func throttleNothingHeld() {
        var throttle = QiblahAnnouncementThrottle()
        #expect(decide(&throttle, .off, 0) == .quiet)
        _ = decide(&throttle, .turning, 8)
        #expect(decide(&throttle, .turning, 8, at: 0.1) == .quiet)
        _ = decide(&throttle, .aligned, 3, at: 0.5)
        #expect(decide(&throttle, .off, 0, at: 0.6) == .quiet)
    }

    @Test("A11Y-4 turning the compass off forgets the last reading, so the next one is announced at once")
    func throttleResets() {
        var throttle = QiblahAnnouncementThrottle()
        _ = decide(&throttle, .turning, 55)
        _ = decide(&throttle, .off, 0, at: 1)
        let next = decide(&throttle, .turning, 55, at: 1.1)
        #expect(next == .speak)
    }
}
