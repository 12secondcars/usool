import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("Card")
struct CardTests {
    private func content(_ variant: CardVariant) -> some View {
        let onDark = variant == .feature
        return VStack(alignment: .leading, spacing: 4) {
            UsoolText(
                verbatim: "Card title", style: .headline,
                color: onDark ? UsoolColor.Text.onDark : UsoolColor.Text.primary
            )
            UsoolText(
                verbatim: "One idea per card, with a short description that wraps when the text gets large.",
                style: .bodyS,
                color: onDark ? UsoolColor.Text.onDarkMuted : UsoolColor.Text.secondary
            )
        }
    }

    private var gallery: some View {
        VStack(spacing: 12) {
            ForEach(CardVariant.allCases, id: \.self) { variant in
                Card(variant) { content(variant) }
            }
        }
        .padding(20)
    }

    @Test func allFiveVariantsAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "card_variants")
    }

    @Test func allFiveVariantsOnTheSmallPhone() {
        assertSnapshot(of: gallery, name: "card_variants", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test func radiiAndBordersComeFromTheTokens() {
        typealias Variant = CardVariant
        #expect(Variant.standard.cornerRadius == UsoolRadius.xl)
        #expect(Variant.tintGold.cornerRadius == UsoolRadius.xl)
        #expect(Variant.tintGreen.cornerRadius == UsoolRadius.xl)
        #expect(Variant.outlinedGold.cornerRadius == UsoolRadius.xl)
        #expect(Variant.feature.cornerRadius == UsoolRadius.xxl)
        #expect(Variant.standard.borderWidth == 1)
        #expect(Variant.standard.borderColor == UsoolColor.Border.default)
        #expect(Variant.outlinedGold.borderWidth == 2)
        #expect(Variant.outlinedGold.borderColor == UsoolColor.Brand.gold)
        #expect(Variant.feature.fill == UsoolColor.Brand.black)
    }

    @Test func variantsAreExactlyTheFiveInTheUIKit() {
        #expect(CardVariant.allCases.count == 5)
    }

    @Test("default padding and row gap are unchanged: 16 (18 on the feature card) all round, 12 between rows")
    func defaultMetricsAreUnchanged() {
        for variant in CardVariant.allCases {
            let inset = CardMetrics.padding(variant, compact: false)
            let expected = variant == .feature ? UsoolSpace.scale[9] : UsoolSpace.scale[8]
            #expect([inset.top, inset.leading, inset.bottom, inset.trailing] == Array(repeating: expected, count: 4))
        }
        #expect(CardMetrics.rowSpacing(compact: false) == UsoolSpace.scale[6])
    }

    @Test("compact is the prototype's Prayer tab card: 12 top and bottom, 16 at the sides, 8 between rows")
    func compactMetrics() {
        let inset = CardMetrics.padding(.outlinedGold, compact: true)
        #expect(inset.top == UsoolSpace.scale[6] && inset.bottom == UsoolSpace.scale[6])
        #expect(inset.leading == UsoolSpace.scale[8] && inset.trailing == UsoolSpace.scale[8])
        #expect(CardMetrics.rowSpacing(compact: true) == UsoolSpace.scale[4])
    }

    @Test func cardsCarryNoShadow() {
        #expect(!CardVariant.hasShadow)
    }
}
