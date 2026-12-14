import Foundation

extension Qiblah {
    /// Once aligned, the compass stays aligned until the heading is more than this many degrees from the qiblah:
    /// 1° beyond `alignmentToleranceDegrees`, the ±5° that enters the state (G2-31).
    ///
    /// Proposed, not from a spec: PRD §6.11, QA §4.3 and ARCHITECTURE §5.3 give only the ±5° entry. 1° is the
    /// smallest margin that holds against one reporting step of the compass. Core Location sends a new heading only
    /// when it has moved by at least `CLLocationManager.headingFilter`, 1° by default (Apple's documentation), and the
    /// app keeps the default, so the smallest back-and-forth it can report is one 1° step. With a 1° band, a heading
    /// flicking by one step at the edge enters once and does not leave, even before smoothing. The low-pass filter
    /// (α = 0.25) shrinks jitter further: a reading alternating between two values moves the smoothed heading by a
    /// seventh of the gap (α / (2 − α)). 1° is also the unit the instruction is shown in, so the first words after
    /// leaving are "Turn right 6°" (or left), never "Turn right 5°" straight after "You're facing the qiblah".
    /// For Josh to confirm (G2-31 report).
    public static let alignmentExitToleranceDegrees = alignmentToleranceDegrees + 1

    /// The instruction with hysteresis on "aligned", so heading jitter at the ±5° edge does not flip the state
    /// several times a second (re-firing the success haptic and cutting VoiceOver off).
    ///
    /// - Enters aligned when the offset is within `alignmentToleranceDegrees` (inclusive), as `Turn.isAligned`.
    /// - Leaves only when the offset is beyond `alignmentExitToleranceDegrees` (6° is still aligned, 6.01° is not).
    ///   Between the two, the state is whatever it was: aligned if it was aligned, turning if it was turning.
    /// - Otherwise the instruction is exactly `turn(bearing:heading:)?.instruction`: the turn words, degrees and
    ///   sides are unchanged, only the edge of "facing" moves.
    /// - The at-the-Kaʿbah state and the off state (a heading that is not finite: compass off, starting or not
    ///   supported) pass through unchanged, as `.atKaabah` and nil. Neither is aligned, so both forget the alignment
    ///   and the next one is a new entry. A brief dropout must not be passed in as off.
    ///
    /// The success haptic and the announcement of arriving belong to an entry: `isAligned` going from false to true.
    public struct AlignmentTracker: Hashable, Sendable {
        /// True when the last instruction returned was `.facingQiblah`.
        public private(set) var isAligned = false

        public init() {}

        /// `Qiblah.instruction(from:heading:)` with hysteresis on aligned.
        public mutating func instruction(from: Coordinate, heading: Double) -> Instruction? {
            if Qiblah.isAtKaabah(from) {
                isAligned = false
                return .atKaabah
            }
            return instruction(bearing: Qiblah.bearing(from: from), heading: heading)
        }

        /// `Qiblah.turn(bearing:heading:)?.instruction` with hysteresis on aligned. Nil, and not aligned, when either
        /// value is not finite.
        public mutating func instruction(bearing: Double, heading: Double) -> Instruction? {
            guard let turn = Qiblah.turn(bearing: bearing, heading: heading) else {
                isAligned = false
                return nil
            }
            let limit = isAligned ? Qiblah.alignmentExitToleranceDegrees : Qiblah.alignmentToleranceDegrees
            isAligned = abs(turn.offset) <= limit
            return isAligned ? .facingQiblah : turn.instruction
        }
    }
}
