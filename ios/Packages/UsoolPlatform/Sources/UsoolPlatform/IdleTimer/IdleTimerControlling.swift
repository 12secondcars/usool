import UIKit

public enum IdleTimerHolder: Hashable, Sendable {
    case guideMode
    case largeSteps
}

/// Keeps the screen awake in guide and large-steps modes and puts back what it found (PRD §3, §6.7, §6.8; G2-23).
/// Apple: set `isIdleTimerDisabled` "only if necessary" and reset it "when the need no longer exists".
@MainActor
public protocol IdleTimerControlling: AnyObject {
    /// The first hold remembers `UIApplication.isIdleTimerDisabled` and sets it to true. Holding twice is one hold.
    func hold(_ holder: IdleTimerHolder)
    /// Ends that hold. When no hold is left, the remembered value is put back. An unknown holder is ignored.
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
    private var holders: Set<IdleTimerHolder> = []
    private var remembered = false

    public convenience init() {
        self.init(switch: ApplicationIdleTimerSwitch())
    }

    init(switch timerSwitch: any IdleTimerSwitch) {
        self.timerSwitch = timerSwitch
    }

    public func hold(_ holder: IdleTimerHolder) {
        if holders.isEmpty {
            remembered = timerSwitch.isDisabled
            timerSwitch.isDisabled = true
        }
        holders.insert(holder)
    }

    public func release(_ holder: IdleTimerHolder) {
        guard holders.remove(holder) != nil, holders.isEmpty else { return }
        timerSwitch.isDisabled = remembered
    }
}

/// Keeps the holders in memory for tests and previews of screens that hold the timer.
@MainActor
public final class RecordingIdleTimer: IdleTimerControlling {
    public private(set) var activeHolders: Set<IdleTimerHolder> = []

    public init() {}

    public func hold(_ holder: IdleTimerHolder) {
        activeHolders.insert(holder)
    }

    public func release(_ holder: IdleTimerHolder) {
        activeHolders.remove(holder)
    }
}
