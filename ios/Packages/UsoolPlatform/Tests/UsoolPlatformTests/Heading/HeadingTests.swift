import CoreLocation
import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G1-15 heading source: trueHeading when it is ≥ 0, otherwise magneticHeading")
struct HeadingSelectionTests {
    struct Row: Sendable, CustomTestStringConvertible {
        let sample: HeadingSample
        let expected: SelectedHeading?
        let why: String
        var testDescription: String { why }
    }

    static let table: [Row] = [
        Row(sample: .init(trueHeading: 54.6, magneticHeading: 64.9, headingAccuracy: 5),
            expected: .init(degrees: 54.6, reference: .trueNorth), why: "true heading valid → true"),
        Row(sample: .init(trueHeading: 0, magneticHeading: 10.3, headingAccuracy: 5),
            expected: .init(degrees: 0, reference: .trueNorth), why: "true heading exactly 0 counts (≥ 0)"),
        Row(sample: .init(trueHeading: -0.0, magneticHeading: 10.3, headingAccuracy: 5),
            expected: .init(degrees: 0, reference: .trueNorth), why: "negative zero is ≥ 0 and reads as 0"),
        Row(sample: .init(trueHeading: -1, magneticHeading: 64.9, headingAccuracy: 5),
            expected: .init(degrees: 64.9, reference: .magneticNorth), why: "true heading −1 (no location) → magnetic"),
        Row(sample: .init(trueHeading: -0.001, magneticHeading: 359.9, headingAccuracy: 20),
            expected: .init(degrees: 359.9, reference: .magneticNorth), why: "just below 0 → magnetic"),
        Row(sample: .init(trueHeading: .nan, magneticHeading: 12, headingAccuracy: 5),
            expected: .init(degrees: 12, reference: .magneticNorth), why: "true heading NaN → magnetic"),
        Row(sample: .init(trueHeading: 360, magneticHeading: 12, headingAccuracy: 5),
            expected: .init(degrees: 0, reference: .trueNorth), why: "360 reads as 0"),
        Row(sample: .init(trueHeading: -1, magneticHeading: -1, headingAccuracy: 5),
            expected: nil, why: "neither heading valid → nothing"),
        Row(sample: .init(trueHeading: 54.6, magneticHeading: 64.9, headingAccuracy: -1),
            expected: nil, why: "negative accuracy marks the whole reading invalid (CLHeading docs) → nothing"),
        Row(sample: .init(trueHeading: 54.6, magneticHeading: 64.9, headingAccuracy: .nan),
            expected: nil, why: "accuracy NaN → nothing"),
        Row(sample: .init(trueHeading: -1, magneticHeading: .infinity, headingAccuracy: 5),
            expected: nil, why: "magnetic infinite → nothing"),
    ]

    @Test("Heading source selection table", arguments: table)
    func select(_ row: Row) {
        #expect(row.sample.selected == row.expected)
    }

    @Test("A Core Location heading is read field by field")
    func fromCLHeadingFields() {
        let sample = HeadingSample(trueHeading: 12.5, magneticHeading: 22.5, headingAccuracy: 3)
        #expect(sample.trueHeading == 12.5)
        #expect(sample.magneticHeading == 22.5)
        #expect(sample.headingAccuracy == 3)
    }
}

@Suite("G1-15 heading smoothing: α = 0.25 low-pass that turns the short way round")
struct HeadingSmoothingTests {
    struct Step: Sendable, CustomTestStringConvertible {
        let samples: [Double]
        /// The continuous (unwrapped) angle after each sample: what the dial follows.
        let continuous: [Double]
        let why: String
        var testDescription: String { why }
    }

    static let table: [Step] = [
        Step(samples: [350, 10, 10, 10], continuous: [350, 355, 358.75, 361.5625],
             why: "QB-15 350° → 10°: moves +5°, +3.75°, +2.8125° through north, never back through 180°"),
        Step(samples: [359, 1, 1], continuous: [359, 359.5, 359.875],
             why: "359° → 1°: +2° the short way, a quarter at a time"),
        Step(samples: [1, 359, 359, 359], continuous: [1, 0.5, 0.125, -0.15625],
             why: "1° → 359°: −2° the short way, running below 0 rather than jumping to 359°"),
        Step(samples: [10, 350], continuous: [10, 5], why: "10° → 350°: −20° the short way"),
        Step(samples: [0, 180], continuous: [0, -45], why: "exactly opposite: the tie turns anticlockwise"),
        Step(samples: [90, 90], continuous: [90, 90], why: "steady heading stays put"),
        Step(samples: [54.6], continuous: [54.6], why: "first reading is taken as it is"),
    ]

    @Test("Short-way smoothing table", arguments: table)
    func smooth(_ step: Step) {
        var smoother = HeadingSmoother()
        let got = step.samples.compactMap { smoother.update(towards: $0) }
        #expect(got.count == step.continuous.count)
        #expect(zip(got, step.continuous).allSatisfy { abs($0 - $1) < 1e-9 }, "\(got)")
    }

    @Test("The smoothed heading is the continuous angle read in [0, 360)")
    func wrapsForDisplay() throws {
        var smoother = HeadingSmoother()
        for sample in [350.0, 10, 10, 10] { _ = smoother.update(towards: sample) }
        #expect(abs(try #require(smoother.heading) - 1.5625) < 1e-9)
        var down = HeadingSmoother()
        for sample in [1.0, 359, 359, 359] { _ = down.update(towards: sample) }
        #expect(abs(try #require(down.heading) - 359.84375) < 1e-9)
    }

    @Test("No reading yet: no heading")
    func empty() {
        #expect(HeadingSmoother().heading == nil)
        #expect(HeadingSmoother().continuous == nil)
    }

    @Test("A non-finite sample is ignored and never spins the dial")
    func ignoresBadSamples() {
        var smoother = HeadingSmoother()
        _ = smoother.update(towards: 40)
        #expect(smoother.update(towards: .nan) == 40)
        #expect(smoother.update(towards: .infinity) == 40)
        var fresh = HeadingSmoother()
        #expect(fresh.update(towards: .nan) == nil)
        #expect(fresh.continuous == nil)
    }

    @Test("Property: every step moves a quarter of the short-way gap, so never more than 45° and never the long way")
    func sweep() {
        let starts = SeededDoubles(state: 7, range: 0...360).prefix(2_000)
        let targets = SeededDoubles(state: 54, range: 0...360).prefix(2_000)
        for (start, target) in zip(starts, targets) {
            var smoother = HeadingSmoother()
            var previous = smoother.update(towards: start)!
            var gap = (target - start).truncatingRemainder(dividingBy: 360)
            if gap >= 180 { gap -= 360 } else if gap < -180 { gap += 360 }
            for _ in 0..<80 {
                let next = smoother.update(towards: target)!
                let step = next - previous
                #expect(abs(step) <= 45 + 1e-9)
                #expect(step == 0 || (step > 0) == (gap > 0))
                previous = next
            }
            // After 80 steps the gap is 0.75^80 (about 1e-10) of at most 180°: under a millionth of a degree.
            #expect(abs(previous - (start + gap)) < 1e-6)
        }
    }

    @Test("α is 0.25 (ARCHITECTURE §5.3)")
    func alpha() {
        #expect(HeadingSmoother.alpha == 0.25)
    }
}

@Suite("G1-15 headingOrientation follows the interface orientation")
struct HeadingOrientationTests {
    @Test("Interface → Core Location device orientation (UIKit: interface landscape left is device landscape right)",
          arguments: [
              (InterfaceOrientation.portrait, CLDeviceOrientation.portrait),
              (.portraitUpsideDown, .portraitUpsideDown),
              (.landscapeLeft, .landscapeRight),
              (.landscapeRight, .landscapeLeft),
          ])
    func mapping(_ interface: InterfaceOrientation, _ device: CLDeviceOrientation) {
        #expect(interface.headingOrientation == device)
    }

    @Test("An unknown interface orientation leaves the current reference alone")
    func unknown() {
        #expect(InterfaceOrientation.unknown.headingOrientation == nil)
    }
}
