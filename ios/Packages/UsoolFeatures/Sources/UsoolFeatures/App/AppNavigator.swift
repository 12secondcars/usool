import Observation
import UsoolUI

/// The selected tab, one typed stack per tab, and the full-screen cover (ARCHITECTURE §4.1). Deep links, notification
/// taps and the screens' own buttons all go through `open` or `present`.
@MainActor
@Observable
public final class AppNavigator {
    public private(set) var selectedTab: UsoolTab = .today
    public private(set) var cover: AppCover?
    private var paths: [UsoolTab: [AppRoute]] = [:]

    public init() {}

    public func path(for tab: UsoolTab) -> [AppRoute] { paths[tab] ?? [] }

    public func setPath(_ path: [AppRoute], for tab: UsoolTab) { paths[tab] = path }

    public func select(_ tab: UsoolTab) { selectedTab = tab }

    /// Pushes onto the selected tab. Lesson 3.7 is the Prayer tab, so it selects that tab instead.
    public func open(_ route: AppRoute) {
        if route == .lesson(id: PrayerTabLesson.id) {
            select(.prayer)
            return
        }
        paths[selectedTab, default: []].append(route)
    }

    public func present(_ cover: AppCover) { self.cover = cover }

    public func dismissCover() { cover = nil }
}
