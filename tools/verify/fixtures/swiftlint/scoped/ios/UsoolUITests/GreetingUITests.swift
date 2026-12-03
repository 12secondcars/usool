import XCTest

final class GreetingUITests: XCTestCase {
    @MainActor
    func testGreeting() throws {
        let app = XCUIApplication()
        app.launch()
        let label = app.staticTexts.firstMatch.label.first!
        XCTAssertNotNil(label)
    }
}
