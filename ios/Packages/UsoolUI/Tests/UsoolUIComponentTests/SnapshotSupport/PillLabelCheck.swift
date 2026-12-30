import SwiftUI
import UIKit
import UsoolDesign
@testable import UsoolUI

/// What a full-width pill button draws around a long title, read from the pixels: where the label ink lies against
/// the fill, how many lines it takes, and how many lines a word wrap would give at the width the label really has.
/// The view is rendered on black so the green fill and the white label are easy to tell from the background.
@MainActor
struct PillLabelCheck {
    /// The fill's bounds, in points.
    let shape: CGRect
    /// The width the label has inside the pill's side padding.
    let labelWidth: CGFloat
    /// Label pixels outside the rounded rectangle of the fill.
    let outsideShape: Int
    /// Label pixels in a row outside that row's own fill edges (as drawn).
    let outsideFill: Int
    /// Lines of ink drawn.
    let drawnLines: Int
    /// Lines a word wrap gives at `labelWidth`, measuring the words at the size the label really has.
    let wrappedLines: Int
    /// The widest single word at the size the label really has, and its width.
    let widestWord: (word: String, width: CGFloat)

    /// - Parameters:
    ///   - labelSize: the Dynamic Type size the label is set at (the capped size when the view caps its text).
    ///   - fill: the colour of the pill's fill; `ink` the colour of the label.
    init?(
        view: some View,
        title: String,
        device: SnapshotDevice,
        renderedAt: SnapshotTextSize,
        labelSize: DynamicTypeSize,
        fill: PixelProbe.RGB,
        ink: PixelProbe.RGB,
        radius: CGFloat,
        horizontalPadding: CGFloat
    ) {
        guard let probe = PixelProbe(view, device: device, textSize: renderedAt, background: .black) else {
            return nil
        }
        let fillPoints = probe.points(near: fill, tolerance: 6)
        guard let shape = Self.bounds(of: fillPoints) else { return nil }
        let inkPoints = probe.points(near: ink, tolerance: 60)
        guard !inkPoints.isEmpty else { return nil }
        self.shape = shape
        self.labelWidth = shape.width - 2 * horizontalPadding
        outsideShape = inkPoints.filter { !Self.isInside($0, shape: shape, radius: radius) }.count

        var edges: [Int: ClosedRange<CGFloat>] = [:]
        for point in fillPoints {
            let row = Int(point.y * probe.scale)
            let known = edges[row]
            edges[row] = min(known?.lowerBound ?? point.x, point.x)...max(known?.upperBound ?? point.x, point.x)
        }
        outsideFill = inkPoints.filter { point in
            guard let edge = edges[Int(point.y * probe.scale)] else { return true }
            return point.x < edge.lowerBound - 1 || point.x > edge.upperBound + 1
        }.count

        let rows = Set(inkPoints.map { Int($0.y * probe.scale) }).sorted()
        var lines = 0
        var previous: Int?
        for row in rows {
            if previous == nil || row - previous! > 1 { lines += 1 }
            previous = row
        }
        drawnLines = lines

        let words = title.split(separator: " ").map(String.init)
        let measured = words.map { ($0, Self.width(of: $0, at: labelSize)) }
        widestWord = measured.max { $0.1 < $1.1 } ?? ("", 0)
        wrappedLines = Self.wrappedLineCount(words: words, labelWidth: labelWidth, at: labelSize)
    }

    /// The width of `text` set as a full-width button title (body L, bold) at a text size.
    static func width(of text: String, at size: DynamicTypeSize) -> CGFloat {
        UsoolFonts.register()
        let label = UsoolText(verbatim: text, style: .bodyL, weight: .bold, color: UsoolColor.Text.primary)
        let host = UIHostingController(rootView: label.fixedSize().environment(\.dynamicTypeSize, size))
        return host.sizeThatFits(in: CGSize(width: 4000, height: 4000)).width
    }

    /// Lines a word wrap gives at `labelWidth`: words stay whole, so a line breaks only at a space.
    static func wrappedLineCount(words: [String], labelWidth: CGFloat, at size: DynamicTypeSize) -> Int {
        var lines = 1
        var line = ""
        for word in words {
            let candidate = line.isEmpty ? word : line + " " + word
            if width(of: candidate, at: size) <= labelWidth {
                line = candidate
            } else {
                lines += 1
                line = word
            }
        }
        return lines
    }

    private static func bounds(of points: [CGPoint]) -> CGRect? {
        guard let first = points.first else { return nil }
        var (minX, maxX, minY, maxY) = (first.x, first.x, first.y, first.y)
        for point in points {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private static func isInside(_ point: CGPoint, shape: CGRect, radius: CGFloat) -> Bool {
        let inner = shape.insetBy(dx: radius, dy: radius)
        let deltaX = max(inner.minX - point.x, 0, point.x - inner.maxX)
        let deltaY = max(inner.minY - point.y, 0, point.y - inner.maxY)
        return deltaX * deltaX + deltaY * deltaY <= (radius + 0.5) * (radius + 0.5)
    }
}
