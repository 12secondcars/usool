import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testLaunchShowsRootView() {
        let app = XCUIApplication()
        app.launch()
        let root = app.descendants(matching: .any)["root"]
        XCTAssertTrue(root.waitForExistence(timeout: 10), "The root view should appear after launch")
    }
}
