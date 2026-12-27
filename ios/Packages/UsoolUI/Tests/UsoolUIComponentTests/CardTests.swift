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

    @Test func cardsCarryNoShadow() {
        #expect(!CardVariant.hasShadow)
    }

    // The card at its own ideal width around a 100 pt box: the width is the box and the card's two sides.
    private func idealSize(
        _ variant: CardVariant = .standard, sides: CardSides, textSize: SnapshotTextSize
    ) -> CGSize {
        let card = Card(variant, sides: sides) { Color.clear.frame(width: 100, height: 10) }
            .fixedSize(horizontal: true, vertical: false)
        return fittedSize(of: card, width: 375, textSize: textSize)
    }

    // ADR 025 addendum (H-39 aj): at an accessibility size a card may opt into 8 pt sides, so its text is 16 pt wider
    // (8 pt each side, 16 less 8). The card reads the size itself; nothing else about it changes.
    @Test func theNarrowSidesOptionMakesTheTextSixteenPointsWiderAtAnAccessibilitySize() {
        let standard = idealSize(sides: .standard, textSize: .ax5)
        let narrow = idealSize(sides: .narrowAtAccessibilitySizes, textSize: .ax5)
        #expect(standard.width - narrow.width == 16, "\(standard) against \(narrow)")
        #expect(standard.width == 100 + 2 * UsoolSpace.scale[8], "the standard sides are 16 each, \(standard)")
        #expect(narrow.height == standard.height, "the top and bottom padding is the variant's own")
    }

    // "Accessibility sizes" are AX1 to AX5, so the option applies at AX3 too; only the standard sizes are untouched.
    @Test func theNarrowSidesOptionChangesNothingAtTheStandardSizes() {
        let standard = idealSize(sides: .standard, textSize: .standard)
        let narrow = idealSize(sides: .narrowAtAccessibilitySizes, textSize: .standard)
        #expect(narrow == standard)
        #expect(standard.width == 100 + 2 * UsoolSpace.scale[8])
        // Positive controls: the option does change the card at the sizes where it applies.
        for size in [SnapshotTextSize.ax3, .ax5] {
            #expect(
                idealSize(sides: .narrowAtAccessibilitySizes, textSize: size)
                    != idealSize(sides: .standard, textSize: size),
                "\(size)"
            )
        }
    }

    @Test func withoutTheOptionAnAccessibilitySizeKeepsTheVariantsSides() {
        for variant in CardVariant.allCases {
            let large = idealSize(variant, sides: .standard, textSize: .ax5)
            let small = idealSize(variant, sides: .standard, textSize: .standard)
            #expect(large == small, "\(variant)")
        }
    }

    @Test func theNarrowSidesAreTheEightPointStepOfTheScale() {
        #expect(CardSides.narrowAtAccessibilitySizes.padding(for: .standard, isAccessibilitySize: true) == 8)
        #expect(CardSides.narrowAtAccessibilitySizes.padding(for: .feature, isAccessibilitySize: true) == 8)
        #expect(CardSides.narrowAtAccessibilitySizes.padding(for: .standard, isAccessibilitySize: false) == 16)
        #expect(CardSides.narrowAtAccessibilitySizes.padding(for: .feature, isAccessibilitySize: false) == 18)
        #expect(CardSides.standard.padding(for: .feature, isAccessibilitySize: true) == 18)
    }
}
