import SwiftUI
import Testing
import UIKit
@testable import UsoolDesign
@testable import UsoolUI

/// The Opening dedication's own style (ADR 025 addendum, 17 Dec 2026, H-39 (al)): the frame's line pitch, 31.5 pt at
/// the default text size (`prototype/Splash.dc.html:36`, 21 px at 1.5), and no letter tightening. It is the one
/// exception to the table's line height; the "new here" link under the bar keeps the font's own line.
extension SplashDedicationTests {
    /// The distance, in points, between the tops of two lines of "I" drawn white on black: a rendered measurement
    /// of the line pitch, to a third of a point (the render is at 3x).
    func renderedPitch(_ view: some View) -> CGFloat? {
        guard let grid = pixels(SnapshotRenderer.render(view, background: .black)) else { return nil }
        var starts: [Int] = []
        var inBand = false
        for row in 0..<grid.height {
            var ink = false
            for column in 0..<grid.width where grid.bytes[(row * grid.width + column) * 4] > 128 {
                ink = true
                break
            }
            if ink && !inBand { starts.append(row) }
            inBand = ink
        }
        guard starts.count == 2 else { return nil }
        return CGFloat(starts[1] - starts[0]) / SnapshotSettings.scale
    }

    func twoLines(face: OpeningFace) -> OpeningMarkedText {
        OpeningMarkedText("I\nI", face: face, color: .white, alignment: .center)
    }

    @Test func theDedicationIsDrawnAtTheFramesThirtyOneAndAHalfPointPitch() throws {
        let pitch = try #require(renderedPitch(twoLines(face: .dedication)))
        #expect(abs(pitch - 31.5) <= 0.4, "the rendered pitch is \(pitch) pt")
    }

    @Test func theMeasurementSeesTheTablesPitchAsDifferent() throws {  // control
        let table = try #require(renderedPitch(UsoolText(
            verbatim: "I\nI", style: .titleM, color: .white, alignment: .center, lineHeight: .declared
        )))
        #expect(abs(table - 27.5) <= 0.4, "titleM's table pitch is 22 x 1.25 = 27.5 pt, measured \(table)")
        let natural = try #require(renderedPitch(UsoolText(
            verbatim: "I\nI", style: .titleM, color: .white, alignment: .center
        )))
        #expect(abs(natural - 31.5) > 1, "the natural line is \(natural) pt")
        // The link's face draws no pitch of the dedication's either.
        let link = try #require(renderedPitch(twoLines(face: .label(.bodyS, base: .semibold, accent: .extrabold))))
        #expect(abs(link - 31.5) > 5, "the link is drawn at \(link) pt")
    }

    /// What the view applies, read off the value: the dedication carries the 31.5 pt pitch, the link carries no
    /// line height at all.
    @Test func theDedicationCarriesTheFramesPitchAndTheLinkCarriesNone() {
        let pitches = { (view: Any) in ViewProbe.values(of: UsoolLineHeight.self, in: view).map(\.base) }
        #expect(pitches(marked(Samples.openingDedication)) == [31.5])
        let link = twoLines(face: .label(.bodyS, base: .semibold, accent: .extrabold))
        #expect(pitches(link).isEmpty)
        // Control: the reader sees the table's line when a view applies it.
        #expect(pitches(UsoolText(verbatim: "x", style: .titleM, lineHeight: .declared)) == [27.5])
        // The live Opening has exactly the dedication's pitch and nothing else.
        #expect(pitches(layout()) == [31.5])
    }

    /// The width a view takes on one line (offered far more than it needs).
    private func lineWidth(_ view: some View) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view)
        return host.sizeThatFits(in: CGSize(width: 2_000, height: CGFloat.greatestFiniteMagnitude)).width
    }

    @Test func theDedicationsLettersAreNotTightened() {
        let word = "WWWWWWWWWWWWWWWWWWWW"
        let font = UsoolFont.OpeningDedication.font()
        let drawn = lineWidth(OpeningMarkedText(word, face: .dedication, color: .white, alignment: .center))
        let hairline = lineWidth(Text(verbatim: word).font(font).tracking(UsoolFont.ligatureFreeTracking))
        #expect(abs(drawn - hairline) < 0.2, "drawn \(drawn) pt, with only the hairline of tracking \(hairline) pt")
        // Control: titleM's -0.01em (22 pt x -0.01 per letter) over twenty letters is about 4.4 pt narrower, and the
        // measurement sees it.
        let tight = lineWidth(Text(verbatim: word).font(font).tracking(UsoolFont.tracking(.titleM)))
        #expect(hairline - tight > 3, "the tight text is \(tight) pt, the hairline text \(hairline) pt")
    }
}
