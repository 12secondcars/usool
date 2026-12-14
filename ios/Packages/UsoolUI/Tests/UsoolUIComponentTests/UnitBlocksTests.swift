import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("UnitBlocks")
struct UnitBlocksTests {
    private static let locale = Locale(identifier: "en_CA")

    private var gallery: some View {
        VStack(alignment: .leading, spacing: 12) {
            UnitBlocks(units: 2, aloudCount: 2)
            UnitBlocks(units: 4, aloudCount: 0)
            UnitBlocks(units: 3, aloudCount: 2)
            UnitBlocks(units: 4, aloudCount: 2)
            UnitBlocksLegend()
        }
        .padding(20)
    }

    @Test func blocksAndLegendAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "unitblocks_gallery")
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(of: gallery, name: "unitblocks_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func smallPhone() {
        assertSnapshot(of: gallery, name: "unitblocks_small", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test("G2-09 the first aloudCount blocks are aloud, the rest silent")
    func blockStates() {
        #expect(UnitBlocks(units: 4, aloudCount: 2).isAloud == [true, true, false, false])
        #expect(UnitBlocks(units: 3, aloudCount: 2).isAloud == [true, true, false])
        #expect(UnitBlocks(units: 4, aloudCount: 0).isAloud == [false, false, false, false])
    }

    @Test("G2-09 out-of-range inputs are clamped, never crash")
    func clamping() {
        #expect(UnitBlocks(units: 2, aloudCount: 9).isAloud == [true, true])
        #expect(UnitBlocks(units: 2, aloudCount: -1).isAloud == [false, false])
        #expect(UnitBlocks(units: 0, aloudCount: 0).isAloud.isEmpty)
    }

    @Test("A11Y-3 the text alternative says it in words, built from the inputs")
    func textAlternative() {
        #expect(UnitBlocks.summary(units: 4, aloudCount: 2, locale: Self.locale) == "4 units, first two aloud")
        #expect(UnitBlocks.summary(units: 3, aloudCount: 2, locale: Self.locale) == "3 units, first two aloud")
        #expect(UnitBlocks.summary(units: 4, aloudCount: 0, locale: Self.locale) == "4 units, all silent")
        #expect(UnitBlocks.summary(units: 2, aloudCount: 2, locale: Self.locale) == "2 units, first two aloud")
    }

    @Test("A11Y-3 plurals are right: one unit, not 1 units")
    func plurals() {
        #expect(UnitBlocks.unitsText(units: 1) == "1 unit")
        #expect(UnitBlocks.unitsText(units: 2) == "2 units")
        #expect(UnitBlocks.summary(units: 1, aloudCount: 0, locale: Self.locale) == "1 unit, all silent")
        #expect(UnitBlocks.summary(units: 4, aloudCount: 1, locale: Self.locale) == "4 units, first one aloud")
    }

    @Test("A11Y-3 the visible line reads like the prototype: units, a dot, then the voice")
    func visibleLine() {
        #expect(UnitBlocks.line(units: 4, aloudCount: 0, locale: Self.locale) == "4 units · all silent")
        #expect(UnitBlocks.line(units: 3, aloudCount: 2, locale: Self.locale) == "3 units · first two aloud")
    }

    @Test("A11Y-6 aloud and silent blocks differ by more than hue: 3:1 against each other and the legend says which")
    func contrast() {
        // The silent colour is translucent, so measure it as it lies on the white card.
        let onWhite = UsoolColor.Brand.white.mix(with: UsoolColor.Brand.green, by: 0.25, in: .device)
        #expect(Contrast.ratio(UnitBlocks.aloudColor, onWhite) >= 3)
        #expect(Contrast.ratio(UnitBlocks.aloudColor, UsoolColor.Surface.card) >= 3)
    }

    @Test("the legend explains both colours and the unit")
    func legendTexts() {
        #expect(UnitBlocksLegend.texts == ["Quran aloud", "Quran silent", "One block = one prayer-unit"])
    }
}
