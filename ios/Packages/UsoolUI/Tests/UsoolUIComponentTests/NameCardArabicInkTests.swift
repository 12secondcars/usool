import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-77, finding 1. The audit says "Text clipped" at standard size on an element with no label in the NameCard
/// page. The row's only text without a label of its own is the Arabic (`ArabicText`). Measured here: Amiri's
/// diacritics and the last letter of some Names are drawn up to 2 pt above and 5 pt beside the Arabic's own text frame
/// (the same overhang H-34 approves on the takbir). The test pins what makes that harmless: in the row as it is drawn,
/// every pixel of the Arabic's green ink is inside the row's own frame, with its 12 pt of padding, and nothing in the
/// row clips, so no glyph is cut at the default size or at AX3 or AX5.
@MainActor
@Suite("NameCard Arabic ink")
struct NameCardArabicInkTests {
    private let origin: CGFloat = 20
    private var names: [PreviewName] {
        [PreviewSamples.firstName, PreviewSamples.thirdName, PreviewSamples.lastName,
         PreviewSamples.longestTransliterationName,
        ]
    }

    private func row(_ name: PreviewName) -> some View {
        NameCard(
            number: name.number, transliteration: name.transliteration, arabic: name.arabic, english: name.english,
            meaning: name.meaning
        )
        .frame(width: SnapshotDevice.iPhone17.width - 2 * origin)
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyPixelOfTheArabicIsInsideTheRow(size: SnapshotTextSize) throws {
        for name in names {
            let width = SnapshotDevice.iPhone17.width - 2 * origin
            let frame = LayoutMeasure.size(of: row(name), width: width, textSize: size.dynamicType)
            let host = row(name).padding(origin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            let probe = try #require(PixelProbe(host, textSize: size))
            let box = try #require(probe.box(of: PixelProbe.RGB(UsoolColor.Green.s700), tolerance: 40))
            // The Arabic is the row's only green 'ink' besides the English line, so the box is the row's green ink.
            let message = Comment(rawValue: "\(size) \(name.number): green ink \(box), row \(frame)")
            #expect(box.minX >= origin - 0.5 && box.maxX <= origin + frame.width + 0.5, message)
            #expect(box.minY >= origin - 0.5 && box.maxY <= origin + frame.height + 0.5, message)
        }
    }
}
