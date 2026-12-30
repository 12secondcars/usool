import Observation
import SwiftUI

/// The two haptic moments 03 §6 allows ("nothing else").
public enum HapticMoment: Hashable, CaseIterable, Sendable {
    /// `SensoryFeedback.success`, once on entering the aligned state.
    case qiblahAligned
    /// `SensoryFeedback.increase`, on each tap.
    case dhikrTap

    /// The system feedback 03 §6 names for the moment.
    public var feedback: SensoryFeedback {
        switch self {
        case .qiblahAligned: .success
        case .dhikrTap: .increase
        }
    }
}

/// The seam for haptics (ARCHITECTURE §3, ADR 026 §6).
///
/// **Nothing calls `play` in the MVP.** `DhikrCounter` and `QiblahDial` already play exactly these two moments
/// themselves with `.sensoryFeedback`; if a feature also called `play` for the same moment, the phone would buzz
/// twice. This type exists for the gate, for a later screen that has no view of its own to attach feedback to, and
/// for tests.
@MainActor
public protocol Haptics: AnyObject {
    func play(_ moment: HapticMoment)
}

/// Plays through one `.sensoryFeedback(trigger:_:)` at the app's root (SwiftUI plays feedback from a view, not
/// from a call): `play` records the moment and bumps a counter, and the root view observes `playCount` as its
/// trigger and `lastMoment?.feedback` as the feedback.
@MainActor
@Observable
public final class LiveHaptics: Haptics {
    public private(set) var lastMoment: HapticMoment?
    /// Changes on every play, even for the same moment twice in a row, so it works as a trigger value.
    public private(set) var playCount = 0

    public init() {}

    public func play(_ moment: HapticMoment) {
        lastMoment = moment
        playCount += 1
    }
}

/// Keeps every moment played, in order, for tests and previews.
@MainActor
public final class RecordingHaptics: Haptics {
    public private(set) var played: [HapticMoment] = []

    public init() {}

    public func play(_ moment: HapticMoment) {
        played.append(moment)
    }
}
