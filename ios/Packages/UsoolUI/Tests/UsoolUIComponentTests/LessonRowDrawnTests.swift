import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// What `LessonRow` draws, read from rendered pixels: its three icons and the press.
@MainActor
@Suite("LessonRow drawn")
struct LessonRowDrawnTests {
    private static let stage = PathSample.stage3
    /// A title that is plainly not content: tests that need some text and no particular lesson use this one.
    private static let dummyTitle = "Placeholder title"

    private func dummyFace(_ state: LessonRow.State) -> LessonRowFace {
        LessonRowFace(title: Self.dummyTitle, state: state, isPressed: false)
    }

    private func face(
        _ index: Int, state: LessonRow.State, tag: Bool = false, pressed: Bool = false
    ) -> LessonRowFace {
        LessonRowFace(
            title: Self.stage.lessons[index].title, state: state,
            essentialLabel: tag ? PathSample.essentialLabel : nil, isPressed: pressed
        )
    }

    // Design, read from what is drawn. The icon sits 8 pt in from the left edge, centred in the row.

    @Test func theDoneIconIsAGreenDiscWithAWhiteTick() throws {
        let drawn = try #require(PixelProbe(dummyFace(.done)))
        let middle = drawn.pointSize.height / 2
        let disc = drawn.color(x: 8 + 3, y: middle)
        #expect(disc.distance(to: .init(UsoolColor.Green.s700)) <= 2, "disc \(disc)")
        let tick = drawn.nearest(
            to: .init(UsoolColor.Brand.white), in: CGRect(x: 8 + 7, y: middle - 6, width: 12, height: 12)
        )
        #expect(tick.distance(to: .init(UsoolColor.Brand.white)) <= 4, "tick \(tick)")
    }

    // The tick is the frame's path (`M5 12l5 5 9-10`, stroke 3, round) in a 13 pt box centred in the 26 pt disc, not a
    // font symbol: probe the path's two corners and middles and, as a control, the box corner the path never reaches.
    @Test func theDoneTickIsTheFramesStroke3PathInA13PointBox() throws {
        let drawn = try #require(PixelProbe(dummyFace(.done)))
        let middle = drawn.pointSize.height / 2
        let box = CGPoint(x: 8 + (26 - 13) / 2, y: middle - 13 / 2)
        let unit: CGFloat = 13 / FrameTick.grid
        func at(_ across: CGFloat, _ down: CGFloat) -> PixelProbe.RGB {
            drawn.color(x: box.x + across * unit, y: box.y + down * unit)
        }
        let white = PixelProbe.RGB(UsoolColor.Brand.white)
        let green = PixelProbe.RGB(UsoolColor.Green.s700)
        let path = FrameTick.points
        for (start, end) in zip(path, path.dropFirst()) {
            for fraction in [CGFloat(0.5), 0.25, 0.75] {
                let across = start.x + (end.x - start.x) * fraction
                let down = start.y + (end.y - start.y) * fraction
                let found = at(across, down)
                #expect(found.distance(to: white) <= 8, "on the path at \(across), \(down): \(found)")
            }
        }
        // Off the path (the box's top left and bottom right corners) it is the green disc.
        #expect(at(1, 1).distance(to: green) <= 2)
        #expect(at(23, 23).distance(to: green) <= 2)
        // The stroke is 3 units wide: a point 3 units to the side of the middle of the long stroke is green.
        #expect(at(14.5 + 2.23, 12 + 2.0).distance(to: green) <= 8)
    }

    // The path and the stroke come from the frame file, not from a constant this test shares with the view: the done
    // icon in prototype/Path.dc.html is a white svg path with a stroke width, read here as the file has them.
    private static func frameTick(_ filePath: String = #filePath) throws -> (points: [CGPoint], strokeWidth: CGFloat) {
        var url = URL(fileURLWithPath: filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        let text = try String(contentsOf: url.appendingPathComponent("prototype/Path.dc.html"), encoding: .utf8)
        let icon = /<svg[^>]*stroke="#FFFFFF" stroke-width="([0-9.]+)"[^>]*><path d="([^"]+)"/
        let found = try #require(text.firstMatch(of: icon), "the done icon is in the frame")
        let numbers = found.2.matches(of: /-?[0-9]+(?:\.[0-9]+)?/).compactMap { Double($0.output) }
        // "M5 12l5 5 9-10": an absolute move, then relative line segments, in pairs.
        try #require(found.2.hasPrefix("M") && found.2.contains("l") && numbers.count == 6, "\(found.2)")
        var points = [CGPoint(x: numbers[0], y: numbers[1])]
        for pair in stride(from: 2, to: numbers.count, by: 2) {
            let last = points[points.count - 1]
            points.append(CGPoint(x: last.x + numbers[pair], y: last.y + numbers[pair + 1]))
        }
        return (points, CGFloat(try #require(Double(found.1))))
    }

    @Test func theFrameTickPathIsTheFramesThreePoints() throws {
        let frame = try Self.frameTick()
        #expect(FrameTick.grid == 24)
        #expect(frame.points.count == 3)
        #expect(FrameTick.points == frame.points, "the view's points against the frame's own path")
        #expect(FrameTick.strokeUnits == frame.strokeWidth, "the view's stroke against the frame's")
        // It fits its box: every point of the drawn path is inside the rectangle it is given.
        let rect = CGRect(x: 0, y: 0, width: 13, height: 13)
        #expect(rect.contains(FrameTick().path(in: rect).boundingRect))
    }

    @Test func theCurrentIconIsAGoldRingWithAGoldDot() throws {
        let drawn = try #require(PixelProbe(dummyFace(.current)))
        let middle = drawn.pointSize.height / 2
        let ring = drawn.color(x: 8 + 1, y: middle)
        let dot = drawn.color(x: 8 + 13, y: middle)
        let between = drawn.color(x: 8 + 5, y: middle)
        #expect(ring.distance(to: .init(UsoolColor.Brand.gold)) <= 2, "ring \(ring)")
        #expect(dot.distance(to: .init(UsoolColor.Brand.gold)) <= 2, "dot \(dot)")
        #expect(between.distance(to: .init(UsoolColor.Surface.canvas)) <= 2, "between \(between)")
    }

    @Test func theNotStartedIconIsAnEmptyGreyRing() throws {
        let drawn = try #require(PixelProbe(dummyFace(.notStarted)))
        let middle = drawn.pointSize.height / 2
        let ring = drawn.color(x: 8 + 0.75, y: middle)
        let centre = drawn.color(x: 8 + 13, y: middle)
        #expect(ring.distance(to: .init(UsoolColor.Border.radioOff)) <= 2, "ring \(ring)")
        #expect(centre.distance(to: .init(UsoolColor.Surface.canvas)) <= 2, "centre \(centre)")
    }

    @Test func pressedRowsDimToTheEightyTwoPercentOfTheUnpressedRow() throws {
        let unpressed = try #require(PixelProbe(face(2, state: .current, tag: true), background: .black))
        let pressed = try #require(
            PixelProbe(face(2, state: .current, tag: true, pressed: true), background: .black)
        )
        let point = CGPoint(x: 8 + 13, y: unpressed.pointSize.height / 2)
        let before = unpressed.color(x: point.x, y: point.y)
        let expected = before.blended(UsoolMotion.pressOpacity, over: .init(Color.black))
        #expect(pressed.color(x: point.x, y: point.y).distance(to: expected) <= 2)
        #expect(before.distance(to: pressed.color(x: point.x, y: point.y)) > 20, "positive control")
    }
}
