import SwiftUI

/// The prototype's tick: the path `M5 12l5 5 9-10` on a 24 unit grid (`Path.dc.html`, the done lesson's icon). The
/// caller strokes it with round caps and joins, and a line three units wide for the frame's `stroke-width="3"`.
struct FrameTick: Shape {
    /// The frame's grid.
    static var grid: CGFloat { 24 }
    /// The frame's `stroke-width="3"`, in grid units.
    static var strokeUnits: CGFloat { 3 }
    /// The three points of the path, in grid units: start, the low turn, the end.
    static var points: [CGPoint] { [CGPoint(x: 5, y: 12), CGPoint(x: 10, y: 17), CGPoint(x: 19, y: 7)] }

    func path(in rect: CGRect) -> Path {
        let unit = min(rect.width, rect.height) / Self.grid
        let origin = CGPoint(x: rect.midX - unit * Self.grid / 2, y: rect.midY - unit * Self.grid / 2)
        let mapped = Self.points.map { CGPoint(x: origin.x + $0.x * unit, y: origin.y + $0.y * unit) }
        var path = Path()
        path.move(to: mapped[0])
        path.addLine(to: mapped[1])
        path.addLine(to: mapped[2])
        return path
    }
}
