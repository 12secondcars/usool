import SwiftUI
import Testing
@testable import UsoolDesign
@testable import UsoolUI

/// H-50, decided by Josh on 1 Jan 2027: the journey audit reports the per-gram line ("$167.33 per gram", the QA
/// figure) as "Text clipped"; the finding is approved if the line is proven whole up to AX5. A `UsoolText` whose
/// height is not limited cannot be cut by SwiftUI unless one of its words is wider than the room it has (its frame
/// is at least as wide as its glyphs need, PermissionPromptWrapTests), and the tile gives the line all the height it
/// asks for. So this pins, at every text size from xSmall to AX5, on the iPhone SE and the iPhone 17, that every
/// word of the line fits its room, that the line takes no more than that room, and that below `isStacked` (tiles
/// side by side) the QA figure sits on one line, as the audit's frame shows it (97 pt).
@MainActor
@Suite("NisabCard wrap")
struct NisabCardWrapTests {
    /// The QA figure (`-usool-nisab 14223.36,1192.01`, 85 g of gold) and a long one: a currency whose gold price per
    /// gram runs to five figures, written with its code.
    private static let figures: [(code: String, perGram: Decimal)] = [("CAD", 167.33), ("PKR", 40123.45)]
    private static let locale = Locale(identifier: "en_CA")
    private static let phones: [CGFloat] = [SnapshotDevice.iPhoneSE.width, SnapshotDevice.iPhone17.width]

    /// The lesson's side padding (LessonView, `scale[10]`), then the feature card's own.
    private func cardInside(_ phone: CGFloat) -> CGFloat {
        phone - 2 * UsoolSpace.scale[10] - 2 * CardVariant.feature.padding
    }

    /// The width a tile's text has: the whole card inside when the tiles stack, half of it less the gap otherwise.
    private func room(phone: CGFloat, size: DynamicTypeSize) -> CGFloat {
        let inside = cardInside(phone)
        let tile = NisabCard.isStacked(for: size) ? inside : (inside - NisabCard.tileGap) / 2
        return tile - 2 * NisabCard.tilePadding
    }

    private func line(_ text: String) -> some View {
        UsoolText(verbatim: text, style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted)
    }

    @Test(arguments: DynamicTypeSize.allCases)
    func everyWordFitsTheTileAndTheLineTakesNoMoreThanItsRoom(size: DynamicTypeSize) {
        for phone in Self.phones {
            let room = room(phone: phone, size: size)
            for figure in Self.figures {
                let text = NisabCard.perGramLine(figure.perGram, code: figure.code, locale: Self.locale)
                for word in text.split(separator: " ") {
                    let width = LayoutMeasure.size(of: line(String(word)).fixedSize(), width: nil, textSize: size).width
                    #expect(width <= room, "\(phone) \(size) '\(word)' \(width) in \(room)")
                }
                let laidOut = LayoutMeasure.size(of: line(text), width: room, textSize: size)
                #expect(laidOut.width <= room + 0.5, "\(phone) \(size) '\(text)' \(laidOut) in \(room)")
            }
        }
    }

    @Test(arguments: DynamicTypeSize.allCases.filter { !NisabCard.isStacked(for: $0) })
    func theQAFigureSitsOnOneLineWhileTheTilesAreSideBySide(size: DynamicTypeSize) throws {
        let figure = try #require(Self.figures.first)
        let text = NisabCard.perGramLine(figure.perGram, code: figure.code, locale: Self.locale)
        for phone in Self.phones {
            let oneLine = LayoutMeasure.size(of: line(text).fixedSize(), width: nil, textSize: size)
            #expect(oneLine.width <= room(phone: phone, size: size), "\(phone) \(size) '\(text)' \(oneLine.width)")
        }
    }
}
