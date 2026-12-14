import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PrayerTick")
struct PrayerTickTests {
    private func tick(done: Bool = false, future: Bool = false, onToggle: @escaping (Bool) -> Void = { _ in })
        -> PrayerTick {
        PrayerTick(prayerName: "Fajr", isDone: done, isFuture: future, onToggle: onToggle)
    }

    private var gallery: some View {
        HStack(spacing: 20) {
            tick()
            tick(done: true)
            tick(future: true)
            PrayerTickBody(isDone: false, isPressed: true, isEnabled: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(UsoolColor.Brand.black)
    }

    @Test func todoDoneFutureAndPressedAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "prayertick_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5() {
        assertSnapshot(of: gallery, name: "prayertick_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("G2-03 a tap reports the new state through the closure: todo becomes done")
    func tapMarksDone() {
        var received: [Bool] = []
        tick(done: false, onToggle: { received.append($0) }).trigger()
        #expect(received == [true])
    }

    @Test("G2-03 a tap on a done tick reports not done (the screen decides about undo)")
    func tapOnDoneReportsNotDone() {
        var received: [Bool] = []
        tick(done: true, onToggle: { received.append($0) }).trigger()
        #expect(received == [false])
    }

    @Test("G2-03 a future prayer's tick never fires")
    func futureTickIsDisabled() {
        var taps = 0
        let future = tick(future: true, onToggle: { _ in taps += 1 })
        future.trigger()
        #expect(taps == 0)
        #expect(!future.isEnabled)
        #expect(tick().isEnabled)
    }

    @Test("A11Y-3 the label names the prayer and the value says whether it is prayed")
    func labelAndValue() {
        #expect(tick().labelText == "Fajr")
        #expect(tick().valueText == "Not prayed yet")
        #expect(tick(done: true).valueText == "Prayed")
    }

    @Test("A11Y-3 done is the selected trait, todo is not")
    func traits() {
        #expect(tick(done: true).traits.contains(.isSelected))
        #expect(!tick(done: false).traits.contains(.isSelected))
        #expect(tick().traits.contains(.isButton))
    }

    @Test("A11Y-3 a future tick explains why it is dimmed; a tappable one has no hint")
    func hint() {
        #expect(tick(future: true).hintText != nil)
        #expect(tick().hintText == nil)
    }

    @Test("A11Y-1 the hit area is 44 pt although the circle is smaller")
    func hitArea() {
        #expect(PrayerTick.hitSize >= 44)
        #expect(PrayerTick.diameter < PrayerTick.hitSize)
    }

    @Test("A11Y-6 the ring, the gold fill and the check keep 3:1 on their background")
    func contrast() {
        #expect(Contrast.ratio(UsoolColor.Brand.gold, UsoolColor.Brand.black) >= 3)
        #expect(Contrast.ratio(UsoolColor.Ring.todo, UsoolColor.Brand.black) >= 3)
        #expect(Contrast.ratio(UsoolColor.Green.s900, UsoolColor.Brand.gold) >= 3)
    }
}
