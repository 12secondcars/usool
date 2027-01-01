import Observation
import UsoolDomain

/// What the root shows (ARCHITECTURE §4.4, PRD §6.0): the Opening over everything on a cold launch and after 30
/// minutes away, then Welcome and the tour on a first launch, or the tabs.
@MainActor
@Observable
public final class AppRootModel {
    public enum Phase: Equatable, Sendable {
        case welcome
        case tour(PathProgress.StartPoint)
        case tabs
    }

    /// Nil until the first Opening routes.
    public private(set) var phase: Phase?
    public private(set) var isShowingOpening = true
    private var backgroundedAt: ContinuousClock.Instant?

    public init() {}

    /// The Opening is done. On a cold launch it picks the first screen; on a resume the screen under it stays.
    public func openingFinished(firstLaunch: Bool) {
        if phase == nil {
            phase = firstLaunch ? .welcome : .tabs
        }
        isShowingOpening = false
    }

    public func welcomeFinished(startPoint: PathProgress.StartPoint) { phase = .tour(startPoint) }

    public func tourFinished() { phase = .tabs }

    /// "?" on Today: the tour again from its first stop, for the profile's starting point.
    public func replayTour(startPoint: PathProgress.StartPoint) { phase = .tour(startPoint) }

    /// Settings' Reset progress: everything is gone, so Welcome starts again now (PRD §6.17).
    public func progressReset() { phase = .welcome }

    public func didEnterBackground(at instant: ContinuousClock.Instant) { backgroundedAt = instant }

    /// OP-1: back after 30 minutes or more shows the Opening again; sooner, it does not.
    public func didBecomeActive(at instant: ContinuousClock.Instant) {
        guard let backgroundedAt else { return }
        self.backgroundedAt = nil
        if Opening.shouldShow(.resume(afterBackground: instant - backgroundedAt)) {
            isShowingOpening = true
        }
    }
}
