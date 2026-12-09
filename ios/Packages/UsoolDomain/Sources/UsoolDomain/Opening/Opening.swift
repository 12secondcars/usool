/// Opening timing (PRD §6.0, ARCHITECTURE §4.4, QA OP-1 and OP-2). The dedication shows on every cold launch and
/// after 30 minutes away; it moves on once 2.0 s have passed and the first data load is done, and never later than
/// 3.0 s. A tap moves on early, but only after 0.5 s so the dedication is seen.
///
/// Durations are measured by the caller with a monotonic clock (`ContinuousClock`), so changing the device clock
/// does not affect them.
public enum Opening {
    public static let minimumDisplay = Duration.seconds(2)
    public static let hardCap = Duration.seconds(3)
    public static let minimumBeforeTap = Duration.milliseconds(500)
    public static let resumeThreshold = Duration.seconds(30 * 60)

    public enum Launch: Equatable, Sendable {
        /// A cold launch, including one from a notification tap.
        case cold
        /// Back from the background after this long.
        case resume(afterBackground: Duration)
    }

    /// OP-1: true on a cold launch; on a resume, true from 30 minutes away (QA: "resume ≥ 30 min: true").
    /// A negative time away cannot be trusted, so it shows the dedication rather than skip it.
    public static func shouldShow(_ launch: Launch) -> Bool {
        switch launch {
        case .cold: true
        case let .resume(away): away < .zero || away >= resumeThreshold
        }
    }

    /// OP-2: route once `elapsed` ≥ 2.0 s and the data is ready, or at 3.0 s whatever the data.
    public static func shouldRoute(elapsed: Duration, ready: Bool) -> Bool {
        elapsed >= hardCap || (ready && elapsed >= minimumDisplay)
    }

    /// OP-2: a tap anywhere advances only from 0.5 s.
    public static func canAdvanceOnTap(elapsed: Duration) -> Bool {
        elapsed >= minimumBeforeTap
    }

    /// When to route, for a single timer: max(2.0 s, the moment the data was ready), capped at 3.0 s; the cap when
    /// the data is not ready yet.
    public static func routeTime(readyAt: Duration?) -> Duration {
        guard let readyAt else { return hardCap }
        return min(max(readyAt, minimumDisplay), hardCap)
    }
}
