import SwiftUI
import UsoolDesign

/// The tick the frame draws before each tip: the path `M5 12l5 5 9-10` in a 24 unit box, stroke 2.6, round caps and
/// joins, shown at 16 pt (`TourBody.dc.html:199`). Drawn in whatever box it is given.
struct TourTipTick: Shape {
    static let boxUnits: CGFloat = 24
    static let strokeUnits: CGFloat = 2.6
    /// The path's three points, in box units: where it starts, the bottom of the tick, where it ends.
    static let start = CGPoint(x: 5, y: 12)
    static let bottom = CGPoint(x: 10, y: 17)
    static let end = CGPoint(x: 19, y: 7)

    static func stroke(box: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: strokeUnits * box / boxUnits, lineCap: .round, lineJoin: .round)
    }

    func path(in rect: CGRect) -> Path {
        let unit = min(rect.width, rect.height) / Self.boxUnits
        func point(_ unitPoint: CGPoint) -> CGPoint {
            CGPoint(x: rect.minX + unitPoint.x * unit, y: rect.minY + unitPoint.y * unit)
        }
        var path = Path()
        path.move(to: point(Self.start))
        path.addLine(to: point(Self.bottom))
        path.addLine(to: point(Self.end))
        return path
    }
}
