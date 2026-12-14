import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ManualDial")
struct ManualDialTests {
    private let locale = Locale(identifier: "en_CA")

    private func dial(_ degrees: Double = 55, onChange: @escaping (Double) -> Void = { _ in }) -> ManualDial {
        ManualDial(degrees: degrees, onChange: onChange)
    }

    @Test func atTheStartAndTheEndsAtDefaultAndAX3() {
        let states = VStack(spacing: 20) {
            dial(55)
            dial(0)
            dial(359)
        }
        .padding(20)
        assertSnapshot(of: states, name: "manualdial_values", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func disabled() {
        assertSnapshot(
            of: dial().disabled(true).padding(20), name: "manualdial_disabled", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func atAX5() {
        assertSnapshot(
            of: dial().padding(20), name: "manualdial_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-11 the prototype's slider runs 0 to 359 in whole degrees")
    func range() {
        #expect(ManualDial.range == 0...359)
        #expect(ManualDial.sliderStep == 1)
    }

    @Test("A11Y-5 a swipe up adds 5 degrees and a swipe down takes 5 away")
    func adjustableStep() {
        var received: [Double] = []
        let manual = dial(55, onChange: { received.append($0) })
        manual.adjust(.increment)
        manual.adjust(.decrement)
        #expect(received == [60, 50])
    }

    @Test("A11Y-5 the value stops at 0 and at 359; it does not wrap and does not report a change")
    func bounds() {
        var received: [Double] = []
        dial(359, onChange: { received.append($0) }).adjust(.increment)
        dial(0, onChange: { received.append($0) }).adjust(.decrement)
        #expect(received.isEmpty)
        #expect(ManualDial.adjusted(357, .increment) == 359)
        #expect(ManualDial.adjusted(3, .decrement) == 0)
    }

    @Test("A11Y-5 a disabled dial ignores the adjustable action")
    func disabledIgnoresAdjust() {
        var received: [Double] = []
        dial(55, onChange: { received.append($0) }).adjust(.increment, isEnabled: false)
        #expect(received.isEmpty)
    }

    @Test("A11Y-3 the label is the prompt and the value is the heading in degrees")
    func labelAndValue() {
        #expect(dial().labelText == "No compass here? Turn the dial to try it")
        #expect(dial(55).valueText(locale: locale) == "Facing 55 degrees")
        #expect(dial(0).valueText(locale: locale) == "Facing 0 degrees")
        #expect(dial(54.6).valueText(locale: locale) == "Facing 55 degrees")
    }

    @Test("G2-11 a value outside the range is brought inside it")
    func clamping() {
        #expect(ManualDial.clamped(-3) == 0)
        #expect(ManualDial.clamped(400) == 359)
        #expect(ManualDial.clamped(120.4) == 120.4)
    }

    @Test("G2-11 a touch reads whole degrees: the ends of the track are 0 and 359, the middle is 180")
    func touchPosition() {
        let width: CGFloat = 300
        let half = ManualDial.thumbSize / 2
        #expect(ManualDial.value(atPosition: 0, trackWidth: width) == 0)
        #expect(ManualDial.value(atPosition: half, trackWidth: width) == 0)
        #expect(ManualDial.value(atPosition: width - half, trackWidth: width) == 359)
        #expect(ManualDial.value(atPosition: width + 40, trackWidth: width) == 359)
        #expect(ManualDial.value(atPosition: width / 2, trackWidth: width) == 180)
    }

    @Test("G2-11 the thumb sits at the fraction of the range the value is")
    func thumbFraction() {
        #expect(ManualDial.fraction(of: 0) == 0)
        #expect(ManualDial.fraction(of: 359) == 1)
        #expect(ManualDial.fraction(of: 500) == 1)
        #expect(abs(ManualDial.fraction(of: 179.5) - 0.5) < 0.0001)
    }

    @Test("A11Y-1 the slider row is at least 44 pt tall")
    func hitArea() {
        #expect(ManualDial.sliderMinimumHeight >= 44)
    }

    @Test("A11Y-6 the label keeps 4.5:1 on white and the green track keeps 3:1")
    func contrast() {
        #expect(Contrast.ratio(UsoolColor.Text.primary, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.card) >= 3)
    }
}
