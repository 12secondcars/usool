import Foundation
import Testing
@testable import UsoolDomain

/// SplitMix64: a small seeded generator, so the random walk is the same on every run and machine.
private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

/// A heading in [0, 360) after turning `degrees` from north (positive is clockwise).
private func compassHeading(turnedBy degrees: Double) -> Double {
    let wrapped = degrees.truncatingRemainder(dividingBy: 360)
    return wrapped < 0 ? wrapped + 360 : wrapped
}

/// A rose brought to `target` by feeding headings in steps of at most 90°, the way a user turning would.
/// The rose turns against the user, so the heading is always `-angle` (mod 360).
private func roseTurned(to target: Double) -> Qiblah.RoseAngle {
    var rose = Qiblah.RoseAngle()
    var angle = 0.0
    while angle != target {
        angle += min(max(target - angle, -90), 90)
        rose.follow(heading: compassHeading(turnedBy: -angle))
    }
    return rose
}

/// Brute force: the smallest move from `angle` to any of `base + 360k`, searching every k near enough to matter.
private func smallestMove(from angle: Double, toAnyOf base: Double) -> Double {
    let centre = ((angle - base) / 360).rounded()
    return (-3...3)
        .map { base + 360 * (centre + Double($0)) - angle }
        .min { abs($0) < abs($1) } ?? .nan
}

/// One rose driven through a random walk, each event checked against brute force. Each method returns what went
/// wrong, or nil.
private struct RoseWalk {
    private static let tolerance = 1e-9
    private var rose = Qiblah.RoseAngle()
    /// The last finite heading, in (-360, 360), and whether the rose has followed it since the last rest.
    private var heading = 0.0
    private var following = false
    /// How many moves were exactly half a turn, and the largest angle reached: evidence that the walk went there.
    private(set) var halfTurns = 0
    private(set) var largest = 0.0

    /// The compass goes off: the rose rests at the nearest multiple of 360.
    mutating func goOff() -> String? {
        let before = rose.degrees
        let after = rose.rest()
        following = false
        let expected = smallestMove(from: before, toAnyOf: 0)
        guard abs(abs(after - before) - abs(expected)) <= Self.tolerance,
              after.truncatingRemainder(dividingBy: 360) == 0 else {
            return "rest from \(before) went to \(after), brute force moves \(expected)"
        }
        return nil
    }

    /// A bad sample is ignored.
    mutating func badSample(_ bad: Double) -> String? {
        let before = rose.degrees
        return rose.follow(heading: bad) == before ? nil : "a non-finite heading moved the rose from \(before)"
    }

    /// A new heading: the smallest move to `-heading` mod 360, and while following, the negative of the heading's
    /// own short turn (where that is not a tie at exactly half a turn).
    mutating func newHeading(_ next: Double, writtenAs written: Double) -> String? {
        let before = rose.degrees
        let after = rose.follow(heading: written)
        let change = after - before
        defer {
            heading = next
            following = true
            largest = max(largest, abs(after))
        }
        let expected = smallestMove(from: before, toAnyOf: -next)
        let congruence = remainder(after + next, 360)
        guard abs(change) <= 180 + Self.tolerance,
              abs(abs(change) - abs(expected)) <= Self.tolerance,
              abs(congruence) <= Self.tolerance else {
            return "\(before) to \(after) for heading \(written), brute force moves \(expected)"
        }
        if abs(abs(change) - 180) <= Self.tolerance {
            halfTurns += 1
            return nil
        }
        let headingTurn = Qiblah.shortestRotation(from: heading, to: next)
        guard !following || abs(change + headingTurn) <= Self.tolerance else {
            return "rose turned \(change) for a heading turn of \(headingTurn)"
        }
        return nil
    }
}

@Suite("Qiblah rose angle")
struct RoseAngleTests {
    // MARK: QA §4.3

    /// The heading turns +20° (clockwise), so the rose, which keeps its N on north, turns 20° anticlockwise.
    @Test("QB-15: heading 350° to 10° turns the rose 20° the short way, never 340°")
    func shortWayRound() {
        var rose = Qiblah.RoseAngle()
        let before = rose.follow(heading: 350)
        let after = rose.follow(heading: 10)
        #expect(after - before == -20)
        #expect(after - before == -Qiblah.shortestRotation(from: 350, to: 10))

        let back = rose.follow(heading: 350)
        #expect(back - after == 20)
    }

    // MARK: Rest and the first heading

    @Test("A new rose rests at 0, and the first heading takes the short way from there")
    func firstHeadingFromNew() {
        var rose = Qiblah.RoseAngle()
        #expect(rose.degrees == 0)
        #expect(rose.follow(heading: 350) == 10)
        var other = Qiblah.RoseAngle()
        #expect(other.follow(heading: 10) == -10)
        var third = Qiblah.RoseAngle()
        #expect(third.follow(heading: 90) == -90)
    }

    @Test("The first heading after off goes the short way from where the rose rests, whole turns from 0")
    func firstHeadingAfterOff() {
        var rose = roseTurned(to: 1_080 + 40)
        #expect(rose.degrees == 1_120)
        #expect(rose.rest() == 1_080)
        // Facing 350° puts north 10° clockwise of the top: 1,090, not -350 (which would spin the rose three turns).
        #expect(rose.follow(heading: 350) == 1_090)
        #expect(rose.follow(heading: 10) == 1_070)

        var below = roseTurned(to: -725)
        #expect(below.rest() == -720)
        #expect(below.follow(heading: 270) == -630)
        #expect(below.follow(heading: 300) == -660)
    }

    @Test("Going off after +1080° rests where it is; after −725° it moves 5° to −720°")
    func restAfterManyTurns() {
        var clockwise = roseTurned(to: 1_080)
        #expect(clockwise.degrees == 1_080)
        #expect(clockwise.rest() == 1_080)

        var anticlockwise = roseTurned(to: -725)
        #expect(anticlockwise.degrees == -725)
        #expect(anticlockwise.rest() == -720)
    }

    @Test("Going off rests at the nearest multiple of 360°, never more than half a turn away", arguments: [
        (0.0, 0.0), (5, 0), (175, 0), (179, 0), (181, 360), (185, 360), (359, 360), (-185, -360), (-175, 0),
        (1_265, 1_440), (1_255, 1_080), (-1_255, -1_080), (-1_265, -1_440), (10_805, 10_800),
    ])
    func restTable(_ angle: Double, _ rest: Double) {
        var rose = roseTurned(to: angle)
        #expect(rose.degrees == angle)
        #expect(rose.rest() == rest)
        #expect(abs(rest - angle) <= 180)
    }

    @Test("Resting from exactly half a turn goes to a neighbouring multiple of 360°", arguments: [
        180.0, -180, 540, -540, 900,
    ])
    func restAtHalfTurn(_ angle: Double) {
        var rose = roseTurned(to: angle)
        let rest = rose.rest()
        #expect(abs(rest - angle) == 180)
        #expect(rest.truncatingRemainder(dividingBy: 360) == 0)
    }

    @Test("Going off twice stays at rest; the rose keeps no other state")
    func restIsIdempotent() {
        var rose = roseTurned(to: 400)
        #expect(rose.rest() == 360)
        #expect(rose.rest() == 360)
        #expect(rose == roseTurned(to: 360))
    }

    // MARK: Bad and out-of-range headings

    @Test("A heading that is not a number is ignored: the rose stays where it is", arguments: [
        Double.nan, .infinity, -.infinity, .signalingNaN,
    ])
    func nonFiniteIgnored(_ bad: Double) {
        var fresh = Qiblah.RoseAngle()
        #expect(fresh.follow(heading: bad) == 0)
        #expect(fresh == Qiblah.RoseAngle())

        var turned = roseTurned(to: -725)
        #expect(turned.follow(heading: bad) == -725)
        #expect(turned.follow(heading: 0) == -720)
    }

    @Test("A finite heading outside 0°..<360° is the same direction taken mod 360", arguments: [
        (370.0, 10.0), (-10, 350), (720, 0), (-360, 0), (-0.0, 0), (1_000_090, 10), (-1_000_090, 350),
    ])
    func outOfRangeNormalised(_ raw: Double, _ same: Double) {
        for start in [0.0, 1_120, -725] {
            var fed = roseTurned(to: start)
            var reference = roseTurned(to: start)
            #expect(fed.follow(heading: raw) == reference.follow(heading: same))
        }
    }

    // MARK: Property: a long random walk against a brute-force reference

    @Test("A 20,000-step random walk: every move at most half a turn, the angle equal to the plain one mod 360")
    func randomWalk() {
        var generator = SeededGenerator(seed: 0x5EED_0001)
        var walk = RoseWalk()
        var problems: [String] = []
        var heading = 0.0

        for step in 0..<20_000 {
            let roll = Double.random(in: 0..<1, using: &generator)
            let problem: String?
            if roll < 0.05 {
                problem = walk.goOff()
            } else if roll < 0.10 {
                problem = walk.badSample([Double.nan, .infinity, -.infinity][Int.random(in: 0..<3, using: &generator)])
            } else {
                // Mostly small turns, sometimes any jump, sometimes exactly half a turn; written anywhere from
                // three turns below to three turns above 0..<360.
                let kind = Double.random(in: 0..<1, using: &generator)
                if kind < 0.7 {
                    heading += Double.random(in: -15...15, using: &generator)
                } else if kind < 0.9 {
                    heading = Double.random(in: 0..<360, using: &generator)
                } else {
                    heading += 180
                }
                heading = heading.truncatingRemainder(dividingBy: 360)
                let written = heading + 360 * Double(Int.random(in: -3...3, using: &generator))
                problem = walk.newHeading(heading, writtenAs: written)
            }
            if let problem { problems.append("step \(step): \(problem)") }
        }
        #expect(problems.isEmpty, "\(problems.prefix(5))")
        #expect(walk.halfTurns > 100, "the walk should meet the tie at exactly half a turn many times")
        #expect(walk.largest > 1_000, "the walk should wander several turns from 0")
    }
}
