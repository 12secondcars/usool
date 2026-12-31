import Testing
@testable import UsoolPlatform

/// Stands in for `UIApplication.isIdleTimerDisabled` and records every write.
@MainActor
final class FakeIdleTimerSwitch: IdleTimerSwitch {
    private(set) var writes: [Bool] = []
    var isDisabled: Bool {
        didSet { writes.append(isDisabled) }
    }

    init(isDisabled: Bool) {
        self.isDisabled = isDisabled
    }
}

@Suite("G2-23 IdleTimerControlling")
@MainActor
struct IdleTimerTests {
    func makeSubject(startingAs initial: Bool = false) -> (IdleTimerController, FakeIdleTimerSwitch) {
        let fake = FakeIdleTimerSwitch(isDisabled: initial)
        return (IdleTimerController(switch: fake), fake)
    }

    @Test("The first hold remembers the value and keeps the screen awake; the last release puts it back")
    func holdAndRelease() {
        let (timer, fake) = makeSubject()
        timer.hold(.guideMode)
        #expect(fake.isDisabled)
        timer.release(.guideMode)
        #expect(!fake.isDisabled)
        #expect(fake.writes == [true, false])
    }

    @Test("Holding twice with the same name is two holds: each needs its own release")
    func sameHolderTwice() {
        let (timer, fake) = makeSubject()
        timer.hold(.guideMode)
        timer.hold(.guideMode)
        timer.release(.guideMode)
        #expect(fake.isDisabled, "the second hold is still alive")
        timer.release(.guideMode)
        #expect(!fake.isDisabled)
        #expect(fake.writes == [true, false])
    }

    @Test("Two tokens of one kind: dropping one keeps the screen awake, dropping the second restores once")
    func twoTokensOfOneKind() {
        let (timer, fake) = makeSubject()
        var old: IdleTimerHold? = timer.holding(.guideMode)
        var new: IdleTimerHold? = timer.holding(.guideMode)
        old = nil
        #expect(fake.isDisabled, "the new view's hold must survive the old view going away")
        new = nil
        #expect(!fake.isDisabled)
        #expect(fake.writes == [true, false])
        _ = (old, new)
    }

    @Test("Two overlapping holders: the screen stays awake until the second one ends")
    func overlappingHolders() {
        let (timer, fake) = makeSubject()
        timer.hold(.guideMode)
        timer.hold(.largeSteps)
        timer.release(.guideMode)
        #expect(fake.isDisabled, "large steps still holds")
        timer.release(.largeSteps)
        #expect(!fake.isDisabled)
    }

    @Test("It puts back what it found, even when the value was already true")
    func restoresPreviousTrue() {
        let (timer, fake) = makeSubject(startingAs: true)
        timer.hold(.largeSteps)
        timer.release(.largeSteps)
        #expect(fake.isDisabled)
    }

    @Test("A release for a holder that never held is ignored")
    func unknownRelease() {
        let (timer, fake) = makeSubject()
        timer.release(.guideMode)
        #expect(fake.writes.isEmpty)
        timer.hold(.largeSteps)
        timer.release(.guideMode)
        #expect(fake.isDisabled)
    }

    @Test("A holder that is dropped without an explicit end still restores the value")
    func unexpectedRelease() {
        let (timer, fake) = makeSubject()
        var token: IdleTimerHold? = timer.holding(.guideMode)
        #expect(token != nil)
        #expect(fake.isDisabled)
        token = nil
        #expect(!fake.isDisabled, "view disappeared without calling release")
    }

    @Test("Overlapping holders, one dropped unexpectedly and one ended explicitly: restored once, at the end")
    func overlapWithUnexpectedRelease() {
        let (timer, fake) = makeSubject()
        var guide: IdleTimerHold? = timer.holding(.guideMode)
        let large = timer.holding(.largeSteps)
        guide = nil
        #expect(fake.isDisabled, "large steps still holds")
        large.end()
        #expect(!fake.isDisabled)
        large.end()
        #expect(fake.writes == [true, false], "ending twice, and the later drop, write nothing more")
        _ = guide
    }

    @Test("A hold taken again after an earlier one ended works from the restored value")
    func holdAgain() {
        let (timer, fake) = makeSubject()
        timer.hold(.guideMode)
        timer.release(.guideMode)
        timer.hold(.guideMode)
        #expect(fake.isDisabled)
        timer.release(.guideMode)
        #expect(!fake.isDisabled)
    }

    @Test("The recording mock mirrors the same rules")
    func recordingMock() {
        let mock = RecordingIdleTimer()
        mock.hold(.guideMode)
        mock.hold(.largeSteps)
        mock.release(.guideMode)
        #expect(mock.activeHolders == [.largeSteps])
        mock.release(.largeSteps)
        #expect(mock.activeHolders.isEmpty)
        mock.hold(.guideMode)
        mock.hold(.guideMode)
        mock.release(.guideMode)
        #expect(mock.activeHolders == [.guideMode])
        mock.release(.guideMode)
        #expect(mock.activeHolders.isEmpty)
    }
}
