import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77, finding 2. The audit says "Text clipped" for the tour's kicker 'TAB 2 OF 5 · BOTTOM BAR' (a tracked, upper
/// case 12 pt line, the same pattern as the LessonHeader kicker, H-28, and the kickers H-42 (a) approves). This
/// renders every real stop's kicker the way the overlay draws it and checks the drawn ink against the text's frame:
/// nothing is drawn outside it (so nothing a parent could cut), and at the default size, where it is one line, the last
/// glyph is drawn up to the frame's trailing edge.
@MainActor
@Suite("TourOverlay kicker ink")
struct TourKickerInkTests {
    private let origin: CGFloat = 20
    private var kickers: [String] { TourOverlayTests.profiles.flatMap(\.stops).map(\.kicker) }
    private var contentWidth: CGFloat { SnapshotDevice.iPhone17.width - 2 * TourOverlayTests.Overlay.horizontalPadding }

    private func kicker(_ text: String) -> some View {
        UsoolText(verbatim: text, style: TourOverlayTests.Overlay.kickerStyle, color: UsoolColor.Gold.s700)
            .frame(width: contentWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func ink(_ text: String, size: SnapshotTextSize) throws -> (box: CGRect, frame: CGSize) {
        let frame = LayoutMeasure.size(of: kicker(text), width: contentWidth, textSize: size.dynamicType)
        let host = kicker(text).padding(origin).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        let probe = try #require(PixelProbe(host, textSize: size))
        let background = PixelProbe.RGB(UsoolColor.Surface.canvas)
        var (minX, minY, maxX, maxY) = (Int.max, Int.max, -1, -1)
        for row in 0..<probe.pixels.height {
            for column in 0..<probe.pixels.width where probe.isInk(column: column, row: row, against: background) {
                (minX, maxX) = (min(minX, column), max(maxX, column))
                (minY, maxY) = (min(minY, row), max(maxY, row))
            }
        }
        try #require(maxX >= 0, "no ink for \(text)")
        let scale = probe.scale
        let box = CGRect(
            x: CGFloat(minX) / scale - origin, y: CGFloat(minY) / scale - origin,
            width: CGFloat(maxX - minX + 1) / scale, height: CGFloat(maxY - minY + 1) / scale
        )
        return (box, frame)
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyKickerIsDrawnInsideItsFrame(size: SnapshotTextSize) throws {
        for text in kickers {
            let drawn = try ink(text, size: size)
            #expect(drawn.box.minX >= -0.5 && drawn.box.minY >= -0.5, "\(size) '\(text)': ink \(drawn.box)")
            let message = Comment(rawValue: "\(size) '\(text)': ink \(drawn.box), frame \(drawn.frame)")
            #expect(drawn.box.maxX <= drawn.frame.width + 0.5, message)
            #expect(drawn.box.maxY <= drawn.frame.height + 0.5, message)
        }
    }

    @Test func atTheDefaultSizeTheLastGlyphIsDrawnToTheTrailingEdgeOfTheText() throws {
        for text in kickers {
            let drawn = try ink(text, size: .standard)
            let natural = LayoutMeasure.size(
                of: UsoolText(verbatim: text, style: TourOverlayTests.Overlay.kickerStyle).fixedSize(), width: nil
            ).width
            // One line; the ink reaches the text's own width less the last glyph's tracking and side bearing.
            #expect(drawn.box.maxX >= natural - 3, "'\(text)': ink to \(drawn.box.maxX), text \(natural)")
        }
    }
}
