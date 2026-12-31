import Observation
import UsoolDomain

/// When the Opening moves on (PRD §6.0, QA OP-2). The screen feeds it elapsed times from a monotonic clock; the model
/// decides, so its tests never sleep.
///
/// "Ready" is the local startup (store, content pack, profile). The Opening cannot route before it, because the
/// profile says where to go (Welcome or Today); it takes milliseconds. The 3.0 s cap is for the prayer-times
/// refresh, which joins the readiness with Today (G3-05): then the cap routes with the times still loading.
@MainActor
@Observable
final class OpeningModel {
    struct Result: Equatable {
        let firstLaunch: Bool
    }

    private let autoAdvance: Bool
    private(set) var result: Result?
    private(set) var didFail = false
    private(set) var routeCount = 0
    private var firstLaunch: Bool?
    private var readyAt: Duration?
    private var tapped = false

    /// `autoAdvance` is false only under `-usool-opening-hold`: then only a tap moves on.
    init(autoAdvance: Bool = true) {
        self.autoAdvance = autoAdvance
    }

    var showsWelcomeLink: Bool { firstLaunch == true && !didFail }

    /// After a failed startup the begin button says Try again (H-43 (a)); the dedication stays as it is.
    var showsRetry: Bool { didFail }

    /// When the screen should next call `tick`: the route time for what is known so far.
    var nextCheck: Duration { Opening.routeTime(readyAt: readyAt) }

    func ready(at elapsed: Duration, firstLaunch: Bool) {
        guard readyAt == nil else { return }
        readyAt = elapsed
        self.firstLaunch = firstLaunch
        tick(elapsed)
    }

    func failed() { didFail = true }

    /// Try again was pressed: back to loading until the startup reports again. Past 2.0 s, a success routes at once.
    func retry() {
        didFail = false
        tapped = false
    }

    func tick(_ elapsed: Duration) {
        if tapped || (autoAdvance && Opening.shouldRoute(elapsed: elapsed, ready: readyAt != nil)) {
            route()
        }
    }

    /// A tap anywhere, the begin button or the Welcome link.
    func tap(at elapsed: Duration) {
        guard Opening.canAdvanceOnTap(elapsed: elapsed) else { return }
        tapped = true
        route()
    }

    private func route() {
        guard result == nil, !didFail, let firstLaunch else { return }
        result = Result(firstLaunch: firstLaunch)
        routeCount += 1
    }
}
