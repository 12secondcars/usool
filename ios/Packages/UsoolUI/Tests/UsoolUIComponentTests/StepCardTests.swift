import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("StepCard")
struct StepCardTests {
    private let body = "What to do in this step, in a sentence or two."

    private var gallery: some View {
        VStack(spacing: 12) {
            StepCard(number: 1, title: "Step title", count: "Once", level: .essential, text: body)
            StepCard(number: 2, title: "Step title", count: "3 times", level: .recommended, text: body)
            StepCard(number: 5, title: "A short step title", text: body)
        }
        .padding(20)
    }

    @Test func everyVariantAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "stepcard_variants")
    }

    @Test func longContentWrapsWithoutClippingAtAX5() {
        let card = StepCard(
            number: 6, title: "A step with a longer title", count: "3 times", level: .essential,
            text: "What to do in this step, written long enough that it wraps over many lines at the largest size."
        )
        assertSnapshot(of: card.padding(20), name: "stepcard_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("A11Y-3 the tag always has text, Essential or Recommended")
    func everyLevelHasALabel() {
        #expect(StepLevel.essential.label == "Essential")
        #expect(StepLevel.recommended.label == "Recommended")
        for level in StepLevel.allCases {
            #expect(!level.label.isEmpty)
        }
    }

    @Test func essentialIsGreenAndRecommendedIsGold() {
        #expect(StepLevel.essential.tagVariant == .essential)
        #expect(StepLevel.recommended.tagVariant == .recommended)
    }

    @Test func compactWhenThereIsNeitherACountNorALevel() {
        #expect(StepCard(number: 1, title: "t", text: "b").isCompact)
        #expect(!StepCard(number: 1, title: "t", count: "Once", text: "b").isCompact)
        #expect(!StepCard(number: 1, title: "t", level: .essential, text: "b").isCompact)
    }

    @Test("A11Y-3 the number badge reads as a step number")
    func numberLabel() {
        #expect(StepCard(number: 7, title: "t", text: "b").numberLabel == "Step 7")
    }
}
