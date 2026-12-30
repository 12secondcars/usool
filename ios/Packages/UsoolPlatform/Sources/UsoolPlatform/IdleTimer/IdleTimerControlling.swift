import UIKit

public enum IdleTimerHolder: Hashable, Sendable {
    case guideMode
    case largeSteps
}

/// Keeps the screen awake in guide and large-steps modes and puts back what it found (PRD §3, §6.7, §6.8; G2-23).
/// Apple: set `isIdleTimerDisabled` "only if necessary" and reset it "when the need no longer exists".
@MainActor
public protocol IdleTimerControlling: AnyObject {
    /// The first hold remembers `UIApplication.isIdleTimerDisabled` and sets it to true. Holds are counted per
    /// holder: holding twice is two holds, and each one is ended once.
    ///
    /// Features do not call this directly. They call `holding(_:)`, keep the `IdleTimerHold` token, and end it
    /// (`end()`, or let it go). A feature never pairs a token with a raw `release`: the token releases for itself,
    /// so a raw `release` on top would end somebody else's hold. `hold` and `release` are the protocol's
    /// primitives for `holding(_:)` and for implementations.
    func hold(_ holder: IdleTimerHolder)
    /// Ends one hold of that holder. When no hold is left, the remembered value is put back. A holder with no
    /// hold is ignored. Called by `IdleTimerHold`, not by features.
    func release(_ holder: IdleTimerHolder)
}

extension IdleTimerControlling {
    /// Holds, and returns a token that releases the hold when it ends or is dropped. A view keeps the token in its
    /// state: if the view goes away without calling `release`, the token's deinit still puts the screen back.
    public func holding(_ holder: IdleTimerHolder) -> IdleTimerHold {
        hold(holder)
        return IdleTimerHold(holder, on: self)
    }
}

/// One hold, released exactly once: by `end()` or when the last reference goes.
@MainActor
public final class IdleTimerHold {
    private let holder: IdleTimerHolder
    private weak var timer: (any IdleTimerControlling)?
    private var isEnded = false

    init(_ holder: IdleTimerHolder, on timer: any IdleTimerControlling) {
        self.holder = holder
        self.timer = timer
    }

    public func end() {
        guard !isEnded else { return }
        isEnded = true
        timer?.release(holder)
    }

    isolated deinit {
        end()
    }
}

/// The one global flag the controller turns, behind a protocol so a test can watch it.
@MainActor
protocol IdleTimerSwitch: AnyObject {
    var isDisabled: Bool { get set }
}

@MainActor
final class ApplicationIdleTimerSwitch: IdleTimerSwitch {
    var isDisabled: Bool {
        get { UIApplication.shared.isIdleTimerDisabled }
        set { UIApplication.shared.isIdleTimerDisabled = newValue }
    }
}

/// The live controller over `UIApplication.isIdleTimerDisabled`. The first hold remembers the value it found; the
/// last release puts that value back, so another part of the app that had turned the timer off is not undone.
@MainActor
public final class IdleTimerController: IdleTimerControlling {
    private let timerSwitch: any IdleTimerSwitch
    private var holds: [IdleTimerHolder: Int] = [:]
    private var remembered = false

    public convenience init() {
        self.init(switch: ApplicationIdleTimerSwitch())
    }

    init(switch timerSwitch: any IdleTimerSwitch) {
        self.timerSwitch = timerSwitch
    }

    public func hold(_ holder: IdleTimerHolder) {
        if holds.isEmpty {
            remembered = timerSwitch.isDisabled
            timerSwitch.isDisabled = true
        }
        holds[holder, default: 0] += 1
    }

    public func release(_ holder: IdleTimerHolder) {
        guard let count = holds[holder] else { return }
        if count > 1 {
            holds[holder] = count - 1
            return
        }
        holds[holder] = nil
        guard holds.isEmpty else { return }
        timerSwitch.isDisabled = remembered
    }
}

/// Keeps the holders in memory for tests and previews of screens that hold the timer.
@MainActor
public final class RecordingIdleTimer: IdleTimerControlling {
    private var holds: [IdleTimerHolder: Int] = [:]
    public var activeHolders: Set<IdleTimerHolder> { Set(holds.keys) }

    public init() {}

    public func hold(_ holder: IdleTimerHolder) {
        holds[holder, default: 0] += 1
    }

    public func release(_ holder: IdleTimerHolder) {
        guard let count = holds[holder] else { return }
        holds[holder] = count > 1 ? count - 1 : nil
    }
}
