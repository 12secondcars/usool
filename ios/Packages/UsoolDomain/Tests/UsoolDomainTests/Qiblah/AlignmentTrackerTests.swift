import Foundation
import Testing
@testable import UsoolDomain

private func point(_ latitude: Double, _ longitude: Double) -> Qiblah.Coordinate {
    Qiblah.Coordinate(latitude: latitude, longitude: longitude)!
}

private let toronto = point(43.6532, -79.3832)
private let kaabah = point(21.4225, 39.8262)

/// Entries into and exits from "You're facing the qiblah" over a run of instructions. An entry is when the success
/// haptic fires (PRD §6.11, "once per alignment").
private struct Transitions: Equatable {
    var entries = 0
    var exits = 0
}

extension Transitions {
    init(_ instructions: [Qiblah.Instruction?]) {
        var wasFacing = false
        for instruction in instructions {
            let facing = instruction == .facingQiblah
            if facing, !wasFacing { entries += 1 }
            if !facing, wasFacing { exits += 1 }
            wasFacing = facing
        }
    }
}

/// One tracker fed `headings` in order, for a fixed bearing.
private func track(bearing: Double, headings: [Double]) -> [Qiblah.Instruction?] {
    var tracker = Qiblah.AlignmentTracker()
    return headings.map { tracker.instruction(bearing: bearing, heading: $0) }
}

@Suite("Qiblah alignment hysteresis")
struct AlignmentTrackerTests {
    @Test("Enter at ±5° as before; leave only beyond ±6°, 1° wider (proposed, not from a spec)")
    func thresholds() {
        #expect(Qiblah.alignmentToleranceDegrees == 5)
        #expect(Qiblah.alignmentExitToleranceDegrees == 6)
    }

    @Test("QB-14 with hysteresis: Toronto heading 45° says Turn right 10°; heading 52° is aligned")
    func torontoThroughTracker() {
        var tracker = Qiblah.AlignmentTracker()
        #expect(tracker.instruction(from: toronto, heading: 45) == .turnRight(degrees: 10))
        #expect(tracker.isAligned == false)
        #expect(tracker.instruction(from: toronto, heading: 52) == .facingQiblah)
        #expect(tracker.isAligned)
        #expect(tracker.instruction(from: toronto, heading: 45) == .turnRight(degrees: 10))
        #expect(tracker.isAligned == false)
    }

    // MARK: Jitter at the edge

    @Test("Jitter of ±0.5° at the 5° edge enters once and never leaves, on either side", arguments: [1.0, -1.0])
    func jitterAtTheEdge(_ side: Double) {
        // Offsets alternate 5.5° and 4.5° (right of the qiblah) or −5.5° and −4.5° (left), 200 samples.
        let bearing = 90.0
        let headings = (0..<200).map { bearing - side * ($0.isMultiple(of: 2) ? 5.5 : 4.5) }
        let tracked = track(bearing: bearing, headings: headings)
        #expect(Transitions(tracked) == Transitions(entries: 1, exits: 0))
        #expect(tracked.first == (side > 0 ? .turnRight(degrees: 6) : .turnLeft(degrees: 6)))
        #expect(tracked.dropFirst().allSatisfy { $0 == .facingQiblah })

        // Without hysteresis the same samples flip the state on every sample: the bug this fixes.
        let plain = headings.map { Qiblah.turn(bearing: bearing, heading: $0)?.instruction }
        #expect(Transitions(plain) == Transitions(entries: 100, exits: 99))
    }

    @Test("Random jitter within ±0.5° of the edge at Toronto's bearing: one entry, no exit")
    func randomJitterAtToronto() {
        var generator = SeededGenerator(seed: 0x0B14)
        let bearing = Qiblah.bearing(from: toronto)
        var tracker = Qiblah.AlignmentTracker()
        let tracked = (0..<400).map { _ in
            tracker.instruction(from: toronto, heading: bearing - 5 + Double.random(in: -0.5...0.5, using: &generator))
        }
        #expect(Transitions(tracked) == Transitions(entries: 1, exits: 0))
    }

    // MARK: Leaving and coming back

    @Test("A steady turn away leaves once, at the first heading beyond 6°, on either side", arguments: [1.0, -1.0])
    func steadyTurnAway(_ side: Double) throws {
        let bearing = 90.0
        let offsets = Array(stride(from: 0.0, through: 20, by: 0.25))
        let tracked = track(bearing: bearing, headings: offsets.map { bearing - side * $0 })
        #expect(Transitions(tracked) == Transitions(entries: 1, exits: 1))
        let exit = try #require(tracked.firstIndex { $0 != .facingQiblah })
        #expect(offsets[exit] == 6.25)
        #expect(tracked[exit] == (side > 0 ? .turnRight(degrees: 6) : .turnLeft(degrees: 6)))
    }

    @Test("At exactly 6° it stays aligned; just beyond, it leaves")
    func exitBoundary() {
        var tracker = Qiblah.AlignmentTracker()
        #expect(tracker.instruction(bearing: 90, heading: 85) == .facingQiblah)
        #expect(tracker.instruction(bearing: 90, heading: 84) == .facingQiblah)
        #expect(tracker.instruction(bearing: 90, heading: 96) == .facingQiblah)
        #expect(tracker.isAligned)
        #expect(tracker.instruction(bearing: 90, heading: 83.99) == .turnRight(degrees: 6))
        #expect(tracker.isAligned == false)
    }

    @Test("Coming back, between 5° and 6° is still turning; at 5° it enters again")
    func reentry() {
        var tracker = Qiblah.AlignmentTracker()
        #expect(tracker.instruction(bearing: 90, heading: 90) == .facingQiblah)
        #expect(tracker.instruction(bearing: 90, heading: 80) == .turnRight(degrees: 10))
        #expect(tracker.instruction(bearing: 90, heading: 84.5) == .turnRight(degrees: 6))
        #expect(tracker.instruction(bearing: 90, heading: 84.75) == .turnRight(degrees: 5))
        #expect(tracker.instruction(bearing: 90, heading: 85) == .facingQiblah)
    }

    // MARK: Off and at the Kaʿbah pass through

    @Test("Off resets: no heading gives nil and forgets the alignment, so the next one is a new entry", arguments: [
        Double.nan, .infinity, -.infinity,
    ])
    func offResets(_ noHeading: Double) {
        var tracker = Qiblah.AlignmentTracker()
        #expect(tracker.instruction(bearing: 90, heading: 86) == .facingQiblah)
        #expect(tracker.instruction(bearing: 90, heading: noHeading) == nil)
        #expect(tracker == Qiblah.AlignmentTracker())
        // 5.5° would have kept the alignment; after off it is turning, as for a new tracker.
        #expect(tracker.instruction(bearing: 90, heading: 84.5) == .turnRight(degrees: 6))

        let bearing = Qiblah.bearing(from: toronto)
        #expect(tracker.instruction(from: toronto, heading: bearing) == .facingQiblah)
        #expect(tracker.instruction(from: toronto, heading: noHeading) == nil)
        #expect(tracker.isAligned == false)

        #expect(tracker.instruction(bearing: 90, heading: 90) == .facingQiblah)
        #expect(tracker.instruction(bearing: noHeading, heading: 90) == nil)
        #expect(tracker.isAligned == false)
    }

    @Test("QB-13 with hysteresis: at the Kaʿbah passes through, whatever the heading, never aligned", arguments: [
        0.0, 123, .nan,
    ])
    func atTheKaabah(_ heading: Double) {
        var tracker = Qiblah.AlignmentTracker()
        let bearing = Qiblah.bearing(from: toronto)
        #expect(tracker.instruction(from: toronto, heading: bearing) == .facingQiblah)
        #expect(tracker.instruction(from: kaabah, heading: heading) == .atKaabah)
        let plain = Qiblah.instruction(from: kaabah, heading: heading)
        #expect(tracker.instruction(from: kaabah, heading: heading) == plain)
        #expect(tracker.isAligned == false)
        // Leaving the Kaʿbah's radius starts fresh: 5.6° off is turning, as without hysteresis.
        let nearEdge = bearing - 5.6
        #expect(tracker.instruction(from: toronto, heading: nearEdge) == .turnRight(degrees: 6))
        #expect(Qiblah.instruction(from: toronto, heading: nearEdge) == .turnRight(degrees: 6))
    }

    // MARK: Property: the rule, step by step, over a long walk

    @Test("A 20,000-step walk around the qiblah matches the hysteresis rule at every step")
    func randomWalkMatchesRule() {
        var generator = SeededGenerator(seed: 0xA116)
        var tracker = Qiblah.AlignmentTracker()
        let bearing = Qiblah.bearing(from: toronto)
        var offset = 0.0
        var wasFacing = false
        var held = 0
        var notYetIn = 0
        var problems: [String] = []

        for step in 0..<20_000 {
            // Mostly small hand movements, sometimes a jump nearby or anywhere, sometimes the compass off.
            let roll = Double.random(in: 0..<1, using: &generator)
            var heading = Double.nan
            if roll >= 0.02 {
                if roll < 0.07 {
                    offset = Double.random(in: -10...10, using: &generator)
                } else if roll < 0.09 {
                    offset = Double.random(in: -180..<180, using: &generator)
                } else {
                    offset += Double.random(in: -0.7...0.7, using: &generator)
                }
                heading = bearing - offset
            }
            let got = tracker.instruction(from: toronto, heading: heading)
            let plain = Qiblah.turn(bearing: bearing, heading: heading)

            // The rule, case by case.
            let expected: Qiblah.Instruction?
            switch plain.map({ abs($0.offset) }) {
            case nil: expected = nil
            case let size? where size <= 5: expected = .facingQiblah
            case let size? where size > 6: expected = plain?.instruction
            default:
                expected = wasFacing ? .facingQiblah : plain?.instruction
                if wasFacing { held += 1 } else { notYetIn += 1 }
            }
            if got != expected || tracker.isAligned != (got == .facingQiblah) {
                problems.append("step \(step): offset \(plain?.offset ?? .nan) gave \(String(describing: got))")
            }
            wasFacing = got == .facingQiblah
        }
        #expect(problems.isEmpty, "\(problems.prefix(5))")
        #expect(held > 100, "the walk should often be between 5° and 6° while aligned")
        #expect(notYetIn > 100, "the walk should often be between 5° and 6° while turning")
    }
}
