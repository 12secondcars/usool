import Testing
@testable import Usool

@MainActor
@Test func rootViewIsFindableByUITests() {
    #expect(RootView.accessibilityIdentifier == "root")
}
