import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PrayerTick")
struct PrayerTickTests {
    private typealias Samples = PreviewSamples

    private func tick(
        _ state: PrayerTickState = .todo, index: Int = 0, onToggle: @escaping (Bool) -> Void = { _ in },
        onNotStartedTap: @escaping () -> Void = {}
    ) -> PrayerTick {
        PrayerTick(
            state: state, spokenText: Samples.prayerSpoken(state, index), onToggle: onToggle,
            onNotStartedTap: onNotStartedTap
        )
    }

    private var gallery: some View {
        HStack(spacing: 20) {
            tick(.todo)
            tick(.done)
            tick(.notStarted)
            PrayerTickBody(state: .todo, isPressed: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(UsoolColor.Brand.black)
    }

    @Test func todoDoneNotStartedAndPressedAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "prayertick_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5() {
        assertSnapshot(of: gallery, name: "prayertick_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // MARK: Taps

    @Test("G2-03 a tap on a todo tick reports done through the closure")
    func tapMarksDone() {
        var received: [Bool] = []
        tick(.todo, onToggle: { received.append($0) }).trigger()
        #expect(received == [true])
    }

    @Test("G2-03 a tap on a done tick reports not done (the screen decides about undo)")
    func tapOnDoneReportsNotDone() {
        var received: [Bool] = []
        tick(.done, onToggle: { received.append($0) }).trigger()
        #expect(received == [false])
    }

    @Test("G2-03 a tap on a not-started tick goes out through its own closure and never toggles (PRD 6.3, H-39 d)")
    func notStartedTapDoesNotToggle() {
        var toggles = 0
        var notStartedTaps = 0
        tick(.notStarted, onToggle: { _ in toggles += 1 }, onNotStartedTap: { notStartedTaps += 1 }).trigger()
        #expect(toggles == 0)
        #expect(notStartedTaps == 1)
    }

    @Test("G2-03 only a not-started tap reaches onNotStartedTap")
    func otherStatesDoNotCallNotStarted() {
        var notStartedTaps = 0
        tick(.todo, onNotStartedTap: { notStartedTaps += 1 }).trigger()
        tick(.done, onNotStartedTap: { notStartedTaps += 1 }).trigger()
        #expect(notStartedTaps == 0)
    }

    @Test("G2-03 a not-started tick is not disabled: the view applies no `.disabled`, so it still takes the tap")
    func notStartedIsNotDisabled() {
        // Positive control: the same reader finds a `.disabled` put on this very tick.
        #expect(ViewReflection.disabledModifiers(in: tick(.notStarted).disabled(true)) > 0)
        #expect(ViewReflection.disabledModifiers(in: tick(.notStarted)) == 0)
    }

    // MARK: What VoiceOver gets (read from the modifiers the view applies)

    private func applied(_ state: PrayerTickState, index: Int = 0) -> [ViewReflection.Attachment] {
        ViewReflection.attachments(in: tick(state, index: index))
    }

    @Test("A11Y-3 the label is the approved sentence, with the time, in one element: marked")
    func spokenDone() {
        let labels = applied(.done).flatMap(\.labels)
        #expect(labels == ["Fajr, 6:04 AM, prayed"])
    }

    @Test("A11Y-3 the label is the approved sentence, with the time, in one element: not marked yet")
    func spokenTodo() {
        let labels = applied(.todo).flatMap(\.labels)
        #expect(labels == ["Fajr, 6:04 AM, not marked yet. Double-tap to mark as prayed."])
    }

    @Test("A11Y-3 the label is the approved sentence, with the time, in one element: not started")
    func spokenNotStarted() {
        let labels = applied(.notStarted).flatMap(\.labels)
        #expect(labels == ["Fajr starts at 6:04 AM."])
    }

    @Test("A11Y-3 the tick speaks exactly what the caller gave it: no value and no hint of its own")
    func nothingElseIsSpoken() {
        for state in [PrayerTickState.todo, .done, .notStarted] {
            let all = applied(state, index: 3)
            #expect(all.flatMap(\.labels) == [Samples.prayerSpoken(state, 3)])
            // Positive control for "no value, no hint": `ViewReflectionTests.findsLabelValueHintAndTraitsOnAView`.
            #expect(all.flatMap(\.values).isEmpty)
            #expect(all.flatMap(\.hints).isEmpty)
        }
    }

    @Test("A11Y-3 done carries the selected trait, so colour is not the only signal; todo and not started do not")
    func selectedTraitIsAppliedByTheView() {
        #expect(applied(.done).contains { $0.has(.isSelected) })
        #expect(applied(.done).contains { $0.has(.isSelected) }, "positive control: the reader sees the trait")
        #expect(!applied(.todo).contains { $0.has(.isSelected) })
        #expect(!applied(.notStarted).contains { $0.has(.isSelected) })
    }

    // MARK: Geometry

    @Test("A11Y-1 the hit area is 44 pt although the circle is smaller")
    func hitArea() {
        #expect(PrayerTick.hitSize >= 44)
        #expect(PrayerTick.diameter < PrayerTick.hitSize)
        #expect(PrayerTick.hitInset == (PrayerTick.hitSize - PrayerTick.diameter) / 2)
    }

    @Test("G2-03 a not-started tick is dimmed whether or not it is pressed; the others dim only while pressed")
    func opacity() {
        #expect(PrayerTickBody.opacity(state: .notStarted, isPressed: false) == PrayerTickBody.notStartedOpacity)
        #expect(PrayerTickBody.opacity(state: .notStarted, isPressed: true) == PrayerTickBody.notStartedOpacity)
        #expect(PrayerTickBody.opacity(state: .todo, isPressed: false) == 1)
        #expect(PrayerTickBody.opacity(state: .done, isPressed: true) == UsoolMotion.pressOpacity)
    }

    @Test("03 §6 the focus ring hugs the 30 pt circle, not the 44 pt hit area")
    func focusRingIsOnTheCircle() {
        // The ring is applied inside the circle view...
        #expect(ViewReflection.values(of: FocusRing<Circle>.self, in: PrayerTickCircle(state: .todo)).count == 1)
        // ...and the 44 pt body only wraps that circle: it applies no ring of its own.
        let body = PrayerTickBody(state: .todo, isPressed: false)
        #expect(ViewReflection.values(of: FocusRing<Circle>.self, in: body, intoBodies: false).isEmpty)
        #expect(ViewReflection.values(of: PrayerTickCircle.self, in: body, intoBodies: false).count == 1)
    }

    @Test("A11Y-6 the ring, the gold fill and the check keep 3:1 on their background")
    func contrast() {
        #expect(Contrast.ratio(UsoolColor.Brand.gold, UsoolColor.Brand.black) >= 3)
        #expect(Contrast.ratio(UsoolColor.Ring.todo, UsoolColor.Brand.black) >= 3)
        #expect(Contrast.ratio(UsoolColor.Green.s900, UsoolColor.Brand.gold) >= 3)
    }

    @Test("A11Y-6 the dimmed ring of a not-started tick, as composited on the black card, keeps 3:1 (03 §8)")
    func notStartedRingContrast() {
        let opacity = PrayerTickBody.notStartedOpacity
        // The ring is drawn at `opacity` over the card's black, so measure the colour that results.
        let composited = UsoolColor.Ring.todo.mix(with: UsoolColor.Brand.black, by: 1 - opacity, in: .device)
        #expect(Contrast.ratio(composited, UsoolColor.Brand.black) >= 3.0)
        // Positive control: the same measurement says 0.5 fails, so the test can tell the two apart.
        let prototype = UsoolColor.Ring.todo.mix(with: UsoolColor.Brand.black, by: 0.5, in: .device)
        #expect(Contrast.ratio(prototype, UsoolColor.Brand.black) < 3.0)
    }
}
