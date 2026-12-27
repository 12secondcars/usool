import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("UnitBlocks")
struct UnitBlocksTests {
    private typealias Samples = PreviewSamples
    private static let locale = SnapshotSettings.locale

    private var gallery: some View {
        VStack(alignment: .leading, spacing: 12) {
            UnitBlocks(units: 2, firstTwoAloud: true)
            UnitBlocks(units: 4, firstTwoAloud: false)
            UnitBlocks(units: 3, firstTwoAloud: true)
            UnitBlocks(units: 4, firstTwoAloud: true)
            UnitBlocksLegend()
        }
        .padding(20)
    }

    @Test func blocksAndLegendAtDefaultAndAX3OnBothPhones() {
        assertSnapshot(of: gallery, name: "unitblocks_gallery", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(of: gallery, name: "unitblocks_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func smallPhone() {
        assertSnapshot(of: gallery, name: "unitblocks_small", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test("G2-09 when the first two are aloud, blocks 1 and 2 are dark and the rest light; otherwise all light")
    func blockStates() {
        #expect(UnitBlocks(units: 4, firstTwoAloud: true).isAloud == [true, true, false, false])
        #expect(UnitBlocks(units: 3, firstTwoAloud: true).isAloud == [true, true, false])
        #expect(UnitBlocks(units: 2, firstTwoAloud: true).isAloud == [true, true])
        #expect(UnitBlocks(units: 4, firstTwoAloud: false).isAloud == [false, false, false, false])
    }

    @Test("G2-09 a negative count draws no blocks and never crashes")
    func clamping() {
        #expect(UnitBlocks(units: 0, firstTwoAloud: true).isAloud.isEmpty)
        #expect(UnitBlocks(units: -3, firstTwoAloud: false).isAloud.isEmpty)
    }

    /// The prototype's `Times` frame writes, for each prayer, "{units} units · first two aloud" or "all silent".
    private static func prototypeLine(_ index: Int) -> String {
        let voice = Samples.prayerAloud[index] ? "first two aloud" : "all silent"
        return "\(Samples.prayerUnits[index]) units · \(voice)"
    }

    @Test("A11Y-3 for every prayer the visible line equals what the prototype shows")
    func visibleLinePerPrayer() {
        for index in 0..<5 {
            let line = UnitBlocks.line(
                units: Samples.prayerUnits[index], firstTwoAloud: Samples.prayerAloud[index], locale: Self.locale
            )
            #expect(line == Self.prototypeLine(index), "prayer \(Samples.prayerNames[index])")
        }
    }

    @Test("A11Y-3 for every prayer the spoken text says the same as the visible line, with a comma")
    func textAlternativePerPrayer() {
        for index in 0..<5 {
            let spoken = UnitBlocks.summary(
                units: Samples.prayerUnits[index], firstTwoAloud: Samples.prayerAloud[index], locale: Self.locale
            )
            #expect(
                spoken == Self.prototypeLine(index).replacingOccurrences(of: " · ", with: ", "),
                "prayer \(Samples.prayerNames[index])"
            )
        }
    }

    @Test("A11Y-3 plurals are right: one unit, not 1 units (in the fixed snapshot locale)")
    func plurals() {
        #expect(UnitBlocks.unitsText(units: 1, locale: Self.locale) == "1 unit")
        #expect(UnitBlocks.unitsText(units: 2, locale: Self.locale) == "2 units")
        #expect(UnitBlocks.summary(units: 1, firstTwoAloud: false, locale: Self.locale) == "1 unit, all silent")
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
