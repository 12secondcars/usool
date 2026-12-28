import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77. The audit reported low contrast on the QuranBlock translation ('Say: He is God, the One, ...') at AX3 in one
/// pass, and not at the default size or AX5. The translation is `Text.secondary` on the panel's `Surface.canvas`. This
/// checks the tokens, and then the rendered block at the three sizes: the translation's solid pixels against the
/// panel behind it, and that the panel is the canvas token (nothing translucent or tinted sits behind the text).
@MainActor
@Suite("QuranBlock translation contrast")
struct QuranBlockTranslationContrastTests {
    private typealias Samples = PreviewSamples

    private var block: some View {
        QuranBlock(
            reference: Samples.ikhlasHeading, arabic: Samples.ikhlasArabic,
            transliteration: Samples.ikhlasTransliteration, english: Samples.ikhlasEnglish
        )
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @Test func theTokensGiveAtLeast4Point5() {
        let ratio = PixelProbe.RGB(UsoolColor.Text.secondary).contrast(with: PixelProbe.RGB(UsoolColor.Surface.canvas))
        #expect(ratio >= 4.5, "secondary on canvas \(ratio)")
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theTranslationIsReadableOnThePanelAtEverySize(size: SnapshotTextSize) throws {
        let probe = try #require(PixelProbe(block, textSize: size))
        let text = PixelProbe.RGB(UsoolColor.Text.secondary)
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let whole = CGRect(origin: .zero, size: probe.pointSize)
        let core = probe.nearest(to: text, in: whole)
        #expect(core.contrast(with: canvas) >= 4.5, "\(size): darkest secondary-like pixel \(core) on canvas")
        #expect(!probe.points(near: canvas, tolerance: 2).isEmpty, "\(size): no pixel of the canvas token in the block")
        // Every pixel that is the text colour (close to the token) sits on the canvas token or an edge blend of it.
        let solid = probe.points(near: text, tolerance: 6)
        #expect(!solid.isEmpty, "\(size): no pixel of the translation's colour")
        for point in solid.prefix(400) {
            let around = probe.nearest(to: canvas, in: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
            let message = Comment(rawValue: "\(size): beside \(point) the nearest panel pixel is \(around)")
            #expect(around.isClose(to: canvas, tolerance: 3), message)
        }
    }
}
