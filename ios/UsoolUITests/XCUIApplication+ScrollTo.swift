import XCTest

extension XCUIApplication {
    /// Scrolls the first scroll view until `element` can be tapped, in drags of a third of the view without momentum.
    /// A swipe on the iPhone SE moves more than a screen, so it can carry a button from below the view to above it
    /// between two looks, and a swipe that ends near the tab bar can land on a tab and leave the page.
    @MainActor
    func scroll(to element: XCUIElement, attempts: Int = 60, file: StaticString = #filePath, line: UInt = #line) {
        let view = scrollViews.firstMatch
        for _ in 0..<attempts where !(element.exists && element.isHittable) {
            let start = view.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            let end = view.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.37))
            // Holding at the end leaves the view where the finger stopped.
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached", file: file, line: line)
    }
}
