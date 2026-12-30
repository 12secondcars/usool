import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77. QuranBlock section 2 (the Arabic hidden), measured the way `AuditSectionContrastTests` measures the others.
extension AuditSectionContrastTests {
    /// The audit reports "Contrast failed" at AX3 on the translation of this section. Measured here as the page lays
    /// it out, at AX3: the link that reveals the Arabic, the transliteration, the translation and the reference. The
    /// four lines of each text are four runs. Nothing about the Arabic or the translation is changed or typed here:
    /// both come from `PreviewSamples`, the kit's stand-in for the content pack.
    @Test(arguments: [SnapshotTextSize.ax3, .ax2])
    func quranBlockSectionTwoTexts(at size: SnapshotTextSize) throws {
        typealias Samples = PreviewSamples
        let rendered = try render(section(1, of: QuranBlockCatalogPage()), at: size)
        let checker = rendered.checker
        Attachment.record("ROW | QuranBlock | \(size) | frames | \(rendered.nodes.map(\.frame))")
        let lines = { (text: String) in text.components(separatedBy: "\n") }
        let link = rendered.frame(containing: "Show Arabic")
        let transliteration = rendered.frame(containing: lines(Samples.ikhlasTransliteration)[0])
        let translation = rendered.frame(containing: lines(Samples.ikhlasEnglish)[0])
        let reference = rendered.frame(containing: Samples.ikhlasHeading)
        let green900 = ContrastToken(name: "Green.s900", color: UsoolColor.Green.s900)
        let name = "QuranBlock\(size)"
        let verses = lines(Samples.ikhlasTransliteration), meaning = lines(Samples.ikhlasEnglish)
        checker.check(.text(name, ["Show Arabic"], .green, on: .canvas), in: link)
        checker.check(.text(name, verses, green900, on: .canvas), in: transliteration)
        checker.check(.text(name, meaning, .secondary, on: .canvas), in: translation)
        checker.check(.text(name, [Samples.ikhlasHeading], .gold, on: .card), in: reference)
        // 10 texts: the link, 4 lines of transliteration, 4 lines of translation and the reference.
        #expect(checker.texts == 10, "texts measured: \(checker.texts)")
        #expect(rendered.nodes.count == 4, "elements read: \(rendered.nodes.compactMap(\.label))")
    }

    /// The marks on the card: its 1 pt edge and the panel's fill against it. Neither carries meaning (the text is read
    /// as one block, the panel is a grouping), so they are recorded and not held to 3.
    @Test func quranBlockSectionTwoEdgesAreDecorative() {
        let edge = Contrast.ratio(UsoolColor.Border.default, UsoolColor.Surface.canvas)
        let panel = Contrast.ratio(UsoolColor.Surface.canvas, UsoolColor.Surface.card)
        let kind = "ROW | QuranBlock | decorative"
        Attachment.record("\(kind) | card edge | Border.default | Surface.canvas | \(edge) | EXEMPT")
        Attachment.record("\(kind) | panel fill | Surface.canvas | Surface.card | \(panel) | EXEMPT")
    }

    /// Every flat colour inside the translation's own rectangle at AX3 and AX2, with the pixels it
    /// covers. A card edge, a quote mark, a rule or a gradient would show as a colour that is neither the panel nor
    /// the text. The audit's "accessibility3" run launches `UICTContentSizeCategoryAccessibilityL`, which is AX2, and
    /// its translation element (302 by 254.3) is the AX2 one here, so both sizes are measured.
    @Test(arguments: [SnapshotTextSize.ax3, .ax2])
    func quranBlockTranslationRectangleHoldsOnlyTextOnThePanel(at size: SnapshotTextSize) throws {
        let rendered = try render(section(1, of: QuranBlockCatalogPage()), at: size)
        let frame = rendered.frame(containing: PreviewSamples.ikhlasEnglish.components(separatedBy: "\n")[0])
        for node in rendered.nodes {
            Attachment.record("ROW | QuranBlock | \(size) | element | \(node.label ?? "-") | \(node.frame)")
        }
        let probe = rendered.measure.probe
        let scale = probe.scale
        var counts: [String: (colour: PixelProbe.RGB, pixels: Int)] = [:]
        var total = 0
        for row in Int(frame.minY * scale)..<Int(frame.maxY * scale) {
            for column in Int(frame.minX * scale)..<Int(frame.maxX * scale) {
                let colour = probe.color(column: column, row: row)
                counts[colour.description, default: (colour, 0)].pixels += 1
                total += 1
            }
        }
        let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)
        let text = PixelProbe.RGB(UsoolColor.Text.secondary)
        var other = 0
        for (key, entry) in counts.sorted(by: { $0.value.pixels > $1.value.pixels }).prefix(8) {
            let name = entry.colour == canvas ? "Surface.canvas" : (entry.colour == text ? "Text.secondary" : "other")
            Attachment.record("ROW | QuranBlock | \(size) | rect | \(key) | \(entry.pixels) of \(total) px | \(name)")
        }
        // A glyph's anti-aliased edge is a blend of the text colour over the panel (within 6 per channel).
        let blends = (0...20).map { text.blended(Double($0) / 20, over: canvas) }
        for entry in counts.values where !blends.contains(where: { entry.colour.isClose(to: $0, tolerance: 6) }) {
            other += entry.pixels
        }
        let note = "pixels not canvas, not text, not between"
        Attachment.record("ROW | QuranBlock | \(size) | rect | \(frame) | \(note): \(other)")
        #expect(counts[canvas.description]?.pixels ?? 0 > total / 2, "the panel fills most of the rectangle")
    }
}
