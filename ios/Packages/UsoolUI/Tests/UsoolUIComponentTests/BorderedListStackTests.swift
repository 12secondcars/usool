import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-61: laziness is the caller's choice (`BorderedList(stack:)`), and a highlighted row's border is drawn on the
/// right corners on both stacks, from the row's container value (no total height, no preference). The pictures are
/// drawn at one height, rows of one height, so what a lazy stack estimates is what it is.
@MainActor
@Suite("BorderedList stacks")
struct BorderedListStackTests {
    private static let scale = SnapshotSettings.scale
    private static let inset = BorderedListInset.wordsAndNames
    private static let origin: CGFloat = 20
    private static let rowHeight: CGFloat = 40
    private static let radius = BorderedList<EmptyView>.cornerRadius

    /// A plain 40 pt row, or one that marks itself highlighted the way a highlighted word does.
    private struct TestRow: View {
        let isHighlighted: Bool
        var body: some View {
            Color.clear.frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40)
                .containerValue(\.borderedListHighlighted, isHighlighted)
        }
    }

    private func list(_ stack: BorderedListStack, rows: Int, highlighted: Set<Int>) -> some View {
        BorderedList(inset: Self.inset, stack: stack) {
            ForEach(0..<rows, id: \.self) { TestRow(isHighlighted: highlighted.contains($0)) }
        }
    }

    /// The list drawn 20 pt from the sides and the top. `ImageRenderer` draws nothing inside a `ScrollView` (checked: a
    /// scroll view with a red child came out empty), so the picture is the list on its own. The rows are all 40 pt, so
    /// the height a lazy stack reports outside a scroll view (an estimate from the rows it has measured) is exact.
    private func picture(_ list: some View) throws -> RenderedPixels {
        try #require(RenderedPixels(SnapshotRenderer.render(list.padding(Self.origin))))
    }

    private var green: Color { UsoolColor.Green.s700 }
    private var canvas: Color { UsoolColor.Surface.canvas }

    /// The y of the top of row `index` in a list of `rowHeight` rows with a 1 pt rule between them.
    private func rowTop(_ index: Int) -> CGFloat {
        Self.origin + CGFloat(index) * (Self.rowHeight + UsoolDivider.thickness)
    }

    // MARK: A highlighted last row, 25 rows, both stacks

    @Test("G2-61 a highlighted last row of 25 keeps its border on the list's rounded bottom corners, eager and lazy",
          arguments: [BorderedListStack.eager, .lazy])
    func highlightedLastRow(stack: BorderedListStack) throws {
        let pixels = try picture(list(stack, rows: 25, highlighted: [24]))
        let border = try #require(pixels.bounds(of: green), "\(stack): no highlight border is drawn at all")
        let listBottom = rowTop(24) + Self.rowHeight
        let rowStart = rowTop(24)
        #expect(abs(border.minY - rowStart) < 1, "\(stack): the border starts at \(border.minY), row at \(rowStart)")
        #expect(abs(border.maxY - listBottom) < 1, "\(stack): the border ends at \(border.maxY), list at \(listBottom)")
        #expect(abs(border.minX - Self.origin) < 1 && abs(border.maxX - (402 - Self.origin)) < 1, "\(stack): \(border)")
        // The bottom corners follow the list's curve (the canvas shows at the very corner); the top corners are square.
        #expect(pixels.has(canvas, left: border.minX + 0.5, top: border.maxY - 0.5), "\(stack): bottom left")
        #expect(pixels.has(canvas, left: border.maxX - 0.5, top: border.maxY - 0.5), "\(stack): bottom right")
        #expect(pixels.has(green, left: border.minX + 0.5, top: border.minY + 0.5), "\(stack): top left is square")
        #expect(pixels.has(green, left: border.maxX - 0.5, top: border.minY + 0.5), "\(stack): top right is square")
        // Only that row is marked: nothing green higher up the list.
        #expect(pixels.bounds(of: green, in: CGRect(x: 0, y: 0, width: 402, height: rowTop(24) - 2)) == nil)
    }

    @Test("G2-61 a highlighted first row of 25 keeps its border on the top corners, eager and lazy",
          arguments: [BorderedListStack.eager, .lazy])
    func highlightedFirstRow(stack: BorderedListStack) throws {
        let pixels = try picture(list(stack, rows: 25, highlighted: [0]))
        let border = try #require(pixels.bounds(of: green), "\(stack)")
        #expect(abs(border.minY - Self.origin) < 1 && abs(border.height - Self.rowHeight) < 1, "\(stack): \(border)")
        #expect(pixels.has(canvas, left: border.minX + 0.5, top: border.minY + 0.5), "\(stack): top left")
        #expect(pixels.has(green, left: border.minX + 0.5, top: border.maxY - 0.5), "\(stack): bottom left is square")
    }

    // MARK: A highlighted middle row has square corners

    @Test("G2-61 the border of a row that is neither first nor last has no rounded corner")
    func middleRowShape() {
        let middle = BorderedList<EmptyView>.highlightBorderShape(isFirst: false, isLast: false).cornerRadii
        #expect(middle == RectangleCornerRadii(topLeading: 0, bottomLeading: 0, bottomTrailing: 0, topTrailing: 0))
        let first = BorderedList<EmptyView>.highlightBorderShape(isFirst: true, isLast: false).cornerRadii
        #expect(first.topLeading == Self.radius && first.topTrailing == Self.radius)
        #expect(first.bottomLeading == 0 && first.bottomTrailing == 0)
        let last = BorderedList<EmptyView>.highlightBorderShape(isFirst: false, isLast: true).cornerRadii
        #expect(last.bottomLeading == Self.radius && last.bottomTrailing == Self.radius)
        #expect(last.topLeading == 0 && last.topTrailing == 0)
        let only = BorderedList<EmptyView>.highlightBorderShape(isFirst: true, isLast: true).cornerRadii
        #expect(only.topLeading == Self.radius && only.bottomTrailing == Self.radius)
        #expect(Self.radius == UsoolRadius.xl, "positive control: the radius the shapes are compared with is not 0")
    }

    @Test("G2-61 a highlighted middle row is drawn with square corners, eager and lazy",
          arguments: [BorderedListStack.eager, .lazy])
    func highlightedMiddleRow(stack: BorderedListStack) throws {
        let pixels = try picture(list(stack, rows: 25, highlighted: [12]))
        let border = try #require(pixels.bounds(of: green), "\(stack)")
        #expect(abs(border.minY - rowTop(12)) < 1 && abs(border.height - Self.rowHeight) < 1, "\(stack): \(border)")
        #expect(pixels.has(green, left: border.minX + 0.5, top: border.minY + 0.5), "\(stack): top left")
        #expect(pixels.has(green, left: border.maxX - 0.5, top: border.minY + 0.5), "\(stack): top right")
        #expect(pixels.has(green, left: border.minX + 0.5, top: border.maxY - 0.5), "\(stack): bottom left")
        #expect(pixels.has(green, left: border.maxX - 0.5, top: border.maxY - 0.5), "\(stack): bottom right")
        // Positive control: the same probe on the last row's corner finds the canvas, so a square corner is not all
        // that this reads.
        let last = try picture(list(stack, rows: 25, highlighted: [24]))
        let end = try #require(last.bounds(of: green))
        #expect(!last.has(green, left: end.minX + 0.5, top: end.maxY - 0.5))
    }

    @Test("G2-61 two highlighted rows are each drawn, the first and the last with the list's corners",
          arguments: [BorderedListStack.eager, .lazy])
    func severalHighlightedRows(stack: BorderedListStack) throws {
        let pixels = try picture(list(stack, rows: 25, highlighted: [0, 24]))
        #expect(pixels.has(canvas, left: Self.origin + 0.5, top: Self.origin + 0.5), "\(stack): first row, top left")
        #expect(pixels.has(green, left: Self.origin + 0.5, top: Self.origin + 20), "\(stack): first row, side")
        let bottom = rowTop(24) + Self.rowHeight - 0.5
        #expect(pixels.has(canvas, left: Self.origin + 0.5, top: bottom), "\(stack): last row, bottom left")
        #expect(pixels.has(green, left: Self.origin + 0.5, top: rowTop(24) + 20), "\(stack): last row, side")
    }

    // MARK: A list that is not highlighted draws no highlight

    @Test("G2-61 with no highlighted row the list draws no green, eager and lazy",
          arguments: [BorderedListStack.eager, .lazy])
    func noHighlight(stack: BorderedListStack) throws {
        let pixels = try picture(list(stack, rows: 25, highlighted: []))
        #expect(pixels.bounds(of: green) == nil)
    }
}
