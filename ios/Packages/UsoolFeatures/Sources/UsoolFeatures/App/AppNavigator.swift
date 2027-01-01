import Observation
import UsoolContent
import UsoolUI

/// The selected tab, one typed stack per tab, and the full-screen cover (ARCHITECTURE §4.1). Deep links, notification
/// taps and the screens' own buttons all go through `open` or `present`.
@MainActor
@Observable
public final class AppNavigator {
    public var selectedTab: UsoolTab = .today
    public private(set) var cover: AppCover?
    public var stacks = TabStacks()
    /// The word a lesson's link asked Words to land on; Words reads it once and calls `consumeWordFocus`.
    public private(set) var wordFocus: String?
    /// The lesson that is the Prayer tab (PRD §4.2, §6.10), found by its template once the pack is loaded.
    private var prayerTabLessonId: String?

    public init() {}

    func use(_ content: ContentStore) {
        prayerTabLessonId = content.lessons.first { $0.template == .prayerTimes }?.id
    }

    public func path(for tab: UsoolTab) -> [AppRoute] { stacks[tab] }

    public func setPath(_ path: [AppRoute], for tab: UsoolTab) { stacks[tab] = path }

    public func select(_ tab: UsoolTab) { selectedTab = tab }

    /// Pushes onto the selected tab. The Prayer tab's lesson selects that tab instead, and a word opens the Words tab
    /// at its top, landing on the word (PRD 6.14); the lesson stays on its own tab.
    public func open(_ route: AppRoute) {
        if case let .lesson(id) = route, id == prayerTabLessonId {
            select(.prayer)
            return
        }
        if case let .word(_, wordId) = route {
            stacks[.words] = []
            wordFocus = wordId
            select(.words)
            return
        }
        stacks[selectedTab].append(route)
    }

    /// Puts `route` in place of the screen on top of the selected tab (the next or previous lesson), so back still
    /// returns to what was under it. With nothing pushed it is a plain `open`.
    public func replaceTop(with route: AppRoute) {
        if !stacks[selectedTab].isEmpty { stacks[selectedTab].removeLast() }
        open(route)
    }

    /// Takes the top screen off the selected tab; nothing on a tab's root.
    public func back() {
        if !stacks[selectedTab].isEmpty { stacks[selectedTab].removeLast() }
    }

    /// PRD §4.1 and the frames: the bar shows on each tab's first screen and on the 99 Names (the Names frames draw
    /// it); a pushed lesson, check-in, Qiblah, Circle, Schools compared or Settings has no bar.
    public var showsTabBar: Bool {
        guard let top = path(for: selectedTab).last else { return true }
        return top == .names
    }

    public func consumeWordFocus() { wordFocus = nil }

    public func present(_ cover: AppCover) { self.cover = cover }

    public func dismissCover() { cover = nil }
}

/// One navigation path per tab, addressable by key path (`\.stacks[.path]`) for `NavigationStack(path:)`.
public struct TabStacks: Equatable, Sendable {
    private var routes: [UsoolTab: [AppRoute]] = [:]

    public init() {}

    public subscript(tab: UsoolTab) -> [AppRoute] {
        get { routes[tab] ?? [] }
        set { routes[tab] = newValue }
    }
}
