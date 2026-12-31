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
        TabView(selection: Binding(get: { navigator.selectedTab }, set: { navigator.select($0) })) {
            ForEach(UsoolTab.allCases) { tab in
                Tab(value: tab) {
                    NavigationStack(path: path(for: tab)) {
                        root(tab).navigationDestination(for: AppRoute.self, destination: destination)
                    }
                    .toolbarVisibility(.hidden, for: .tabBar)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if navigator.showsTabBar {
                UsoolTabBar(selection: navigator.selectedTab) { navigator.select($0) }
            }
        }
    }

    private func path(for tab: UsoolTab) -> Binding<[AppRoute]> {
        Binding(get: { navigator.path(for: tab) }, set: { navigator.setPath($0, for: tab) })
    }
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
