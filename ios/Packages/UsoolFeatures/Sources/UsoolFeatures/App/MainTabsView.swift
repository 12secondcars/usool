import SwiftUI
import UsoolUI

/// The five tabs (ARCHITECTURE §4.1): a `TabView` with the system bar hidden and `UsoolTabBar` drawn at the bottom,
/// one `NavigationStack` with a typed path per tab.
struct MainTabsView<Root: View, Destination: View>: View {
    @Bindable private var navigator: AppNavigator
    private let root: (UsoolTab) -> Root
    private let destination: (AppRoute) -> Destination

    init(
        navigator: AppNavigator,
        @ViewBuilder root: @escaping (UsoolTab) -> Root,
        @ViewBuilder destination: @escaping (AppRoute) -> Destination
    ) {
        self.navigator = navigator
        self.root = root
        self.destination = destination
    }

    var body: some View {
        TabView(selection: $navigator.selectedTab) {
            ForEach(UsoolTab.allCases) { tab in
                Tab(value: tab) {
                    NavigationStack(path: $navigator.stacks[tab]) {
                        withTabBar(root(tab))
                            .navigationDestination(for: AppRoute.self) { route in
                                if route == .names {
                                    withTabBar(destination(route))
                                } else {
                                    destination(route)
                                }
                            }
                    }
                    .toolbarVisibility(.hidden, for: .tabBar)
                }
            }
        }
    }

    /// The bar on the screens that show it (`AppNavigator.showsTabBar`: each tab's first screen and the 99 Names),
    /// attached to the screen itself. A SwiftUI inset does not reach into the screens the tab view and the navigation
    /// stack host, so a bar added outside them left the screen's safe area running under it, and a toast's button
    /// sat under the bar where it could not be tapped.
    private func withTabBar(_ screen: some View) -> some View {
        screen.safeAreaInset(edge: .bottom, spacing: 0) {
            UsoolTabBar(selection: navigator.selectedTab) { navigator.select($0) }
                .accessibilityIdentifier(Self.tabBarIdentifier)
        }
    }

    /// The bar's container, so the journey audits can tell an element the bar cuts from one it does not (H-53).
    static var tabBarIdentifier: String { "usool.tabBar" }
}

/// Stands in for a screen whose slice is not built yet (docs/backlog.md, G3 execution plan): the canvas colour and
/// an identifier for the UI tests, no words.
struct PendingScreen: View {
    let id: String

    var body: some View {
        UsoolColor.Surface.canvas
            .ignoresSafeArea()
            .accessibilityElement()
            .accessibilityIdentifier(id)
    }
}
