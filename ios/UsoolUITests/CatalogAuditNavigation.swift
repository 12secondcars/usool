import XCTest

/// How the audit reads the catalog list and brings a row into view.
extension CatalogAuditTests {
    /// Every row the catalog list shows, in order, read while scrolling from the top until two swipes bring
    /// nothing new.
    @MainActor
    func catalogPagesFromTopToBottom(_ app: XCUIApplication) -> [String] {
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "catalog."))
        var ordered: [String] = []
        var swipesWithNothingNew = 0
        while swipesWithNothingNew < 2 {
            let visible = rows.allElementsBoundByIndex
                .sorted { $0.frame.minY < $1.frame.minY }
                .map { String($0.identifier.dropFirst("catalog.".count)) }
            let new = visible.filter { !ordered.contains($0) }
            swipesWithNothingNew = new.isEmpty ? swipesWithNothingNew + 1 : 0
            ordered += new
            app.swipeUp()
        }
        // A swipe can carry a row past the screen. Reading back up catches any row the way down missed.
        var passesUp = 0
        while passesUp < 2 {
            let visible = rows.allElementsBoundByIndex
                .sorted { $0.frame.minY < $1.frame.minY }
                .map { String($0.identifier.dropFirst("catalog.".count)) }
            let missed = visible.filter { !ordered.contains($0) }
            passesUp = missed.isEmpty ? passesUp + 1 : 0
            for page in missed { ordered.append(page) }
            app.swipeDown()
        }
        return ordered
    }

    /// The catalog list is longer than one screen (at AX5 each row is as tall as three), so a row below the fold is
    /// not in the accessibility tree until the list scrolls to it. Scrolls the list (never taps) until the row
    /// exists, down first, as the pages are visited in list order, then back up. Then brings the row wholly into
    /// view with small slow drags: a row that only touches the bottom edge is "hittable" to XCUITest, yet a tap at
    /// its centre lands below the screen and opens nothing (PrayerStructureTable at AX5, y 873.7 of 874).
    @MainActor
    func catalogRow(_ app: XCUIApplication, _ page: String) -> XCUIElement {
        let row = app.buttons["catalog.\(page)"]
        var swipes = 0
        while !row.exists && swipes < 60 {
            app.swipeUp()
            swipes += 1
        }
        swipes = 0
        while !row.exists && swipes < 120 {
            app.swipeDown()
            swipes += 1
        }
        guard row.exists else { return row }
        let window = app.windows.firstMatch.frame
        let barBottom = app.navigationBars.firstMatch.frame.maxY
        let visible = CGRect(x: window.minX, y: barBottom, width: window.width, height: window.maxY - barBottom)
        for _ in 1...8 {
            let drag = CatalogAuditGeometry.dragToReach(row: row.frame, visible: visible)
            if drag == 0 { break }
            let step = max(-visible.height * 0.6, min(visible.height * 0.6, drag))
            let point = { (offsetY: CGFloat) in
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: offsetY / window.height))
            }
            point(visible.midY + step / 2).press(
                forDuration: 0.05, thenDragTo: point(visible.midY - step / 2),
                withVelocity: .slow, thenHoldForDuration: 0.3
            )
            Thread.sleep(forTimeInterval: 0.4)
        }
        return row
    }
}
