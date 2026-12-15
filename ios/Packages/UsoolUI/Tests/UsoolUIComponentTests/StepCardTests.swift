import SwiftUI
import Testing
import UIKit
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

    // MARK: Words stay whole at accessibility sizes (03 §8)

    /// The steps the renderer draws as a `StepCard`, from the lesson files (see `ContentStep.drawnBy`).
    private static func stepCardSteps(compact: Bool) throws -> [ContentStep] {
        try ContentSteps.all().filter { $0.drawnBy == .stepCard && $0.isCompactCard == compact }
    }

    /// Every word of every real title at AX3 and AX5 on both widths, measured against the width the card gives the
    /// title. No word is excepted.
    private func measurements(compact: Bool) throws -> [TitleMeasurement] {
        let kind: TitleKind = compact ? .stepCardCompact : .stepCardDetailed
        var all: [TitleMeasurement] = []
        for step in try Self.stepCardSteps(compact: compact) {
            for size in [SnapshotTextSize.ax3, .ax5] {
                for device in [SnapshotDevice.iPhoneSE, .iPhone17] {
                    all += TitleMeasurement.words(of: step, kind: kind, size: size, device: device)
                }
            }
        }
        return all
    }

    @Test("03 §8 every word of every real detailed StepCard title fits the card's text width at AX3 and AX5")
    func everyWordOfADetailedTitleFits() throws {
        let all = try measurements(compact: false)
        let words = try Self.stepCardSteps(compact: false).map(\.words.count).reduce(0, +)
        #expect(words >= 9, "the scan found the detailed steps")
        #expect(all.count == words * 4, "every word, at 2 sizes on 2 widths")
        for item in all {
            #expect(item.fits, "\(item.description)")
        }
    }

    @Test("03 §8 every word of every real compact StepCard title fits the card's text width at AX3 and AX5")
    func everyWordOfACompactTitleFits() throws {
        let all = try measurements(compact: true)
        let words = try Self.stepCardSteps(compact: true).map(\.words.count).reduce(0, +)
        #expect(words >= 200, "the scan found the compact steps")
        #expect(all.count == words * 4, "every word, at 2 sizes on 2 widths")
        for item in all {
            #expect(item.fits, "\(item.description)")
        }
    }

    @Test("The widest StepCard word is a compact title: congregation, lesson 6.2")
    func widestWordIsCongregation() throws {
        let all = try measurements(compact: true) + measurements(compact: false)
        let widest = try #require(all.filter { $0.size == .ax5 && $0.device == .iPhoneSE }.max { $0.width < $1.width })
        #expect(widest.word.lowercased().hasPrefix("congregation"), "\(widest.description)")
    }

    @Test func theTitlesAreRealAndAreNotThePrayerStepOnes() throws {
        let cards = try ContentSteps.all().filter { $0.drawnBy == .stepCard }
        #expect(cards.count >= 60, "the scan found the steps of the lessons")
        #expect(cards.allSatisfy { $0.lesson != "3.5" }, "lesson 3.5 is drawn by PrayerStep")
    }
}
