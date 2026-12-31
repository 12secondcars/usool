import Observation
import UsoolContent
import UsoolUI

/// The selected tab, one typed stack per tab, and the full-screen cover (ARCHITECTURE §4.1). Deep links, notification
/// taps and the screens' own buttons all go through `open` or `present`.
@MainActor
@Observable
public final class AppNavigator {
    public private(set) var selectedTab: UsoolTab = .today
    public private(set) var cover: AppCover?
    private var paths: [UsoolTab: [AppRoute]] = [:]
    /// The lesson that is the Prayer tab (PRD §4.2, §6.10), found by its template once the pack is loaded.
    private var prayerTabLessonId: String?

    public init() {}

    func use(_ content: ContentStore) {
        prayerTabLessonId = content.lessons.first { $0.template == .prayerTimes }?.id
    }

    public func path(for tab: UsoolTab) -> [AppRoute] { paths[tab] ?? [] }

    public func setPath(_ path: [AppRoute], for tab: UsoolTab) { paths[tab] = path }

    public func select(_ tab: UsoolTab) { selectedTab = tab }

    /// Pushes onto the selected tab. The Prayer tab's lesson selects that tab instead.
    public func open(_ route: AppRoute) {
        if case let .lesson(id) = route, id == prayerTabLessonId {
            select(.prayer)
            return
        }
        paths[selectedTab, default: []].append(route)
    }

    /// PRD §4.1 and the frames: the bar shows on each tab's first screen and on the 99 Names (the Names frames draw
    /// it); a pushed lesson, check-in, Qiblah, Circle, Schools compared or Settings has no bar.
    public var showsTabBar: Bool {
        guard let top = path(for: selectedTab).last else { return true }
        return top == .names
    }

    public func present(_ cover: AppCover) { self.cover = cover }

    public func dismissCover() { cover = nil }
}
