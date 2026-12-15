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

    // Reports the widest word and how far it is from the edge, and does not assert which word it is: the fit tests
    // above fail if a word does not fit; this one fails when the margin is thin enough to need another look.
    @Test("The widest StepCard word and its margin, at AX5 on 375 pt")
    func widestWordAndItsMargin() throws {
        let all = try measurements(compact: true) + measurements(compact: false)
        let narrow = all.filter { $0.size == .ax5 && $0.device == .iPhoneSE }
        let widest = try #require(narrow.max { $0.width < $1.width })
        let margin = widest.available - widest.width
        print("widest StepCard word: \(widest.description); margin \(margin) pt")
        #expect(margin >= 2, "the widest word has \(margin) pt to spare: \(widest.description)")
    }

    @Test("03 §8 both level tags fit the card's text width at AX3 and AX5 on both widths")
    func bothLevelTagsFit() {
        for level in StepLevel.allCases {
            for size in [SnapshotTextSize.ax3, .ax5] {
                for device in [SnapshotDevice.iPhoneSE, .iPhone17] {
                    let tag = TagMeasurement.of(level, size: size, device: device)
                    print(tag.description)
                    // "Recommended" at AX5 on 375 pt is the thin one: 1.3 pt to spare (not-fixed.md). A tag that
                    // wider by that much would wrap inside its own shape.
                    #expect(tag.fits, "\(tag.description)")
                    #expect(tag.margin >= 1, "\(tag.description)")
                }
            }
        }
    }

    // MARK: Rendered: the title is drawn between words (03 §8)

    /// Renders a card with a real title and counts the lines of title ink against a word wrap of the same title.
    private func expectNoWordBreaks(
        title step: ContentStep, level: StepLevel?, size: SnapshotTextSize, kind: TitleKind
    ) throws {
        let device = SnapshotDevice.iPhoneSE
        let card = StepCard(
            number: 3, title: step.title, count: level == nil ? nil : (step.count ?? "Once"), level: level,
            text: body
        )
        let probe = try #require(PixelProbe(card.padding(20), device: device, textSize: size))
        let wrapped = RenderedTitle.wrappedLines(
            of: step.title, width: RenderedTitle.titleWidth(on: device), kind: kind, at: size.dynamicType
        )
        let drawn = RenderedTitle.drawnLines(probe)
        let what = "\"\(step.title)\" (\(step.lesson), \(level.map { "\($0)" } ?? "compact")) at \(size) on 375 pt"
        #expect(drawn == wrapped, "\(what): \(drawn) lines drawn, \(wrapped) by word wrap")
    }

    @Test("03 §8 a rendered compact StepCard title breaks between words at AX3 and AX5 on 375 pt")
    func aRenderedCompactTitleBreaksBetweenWords() throws {
        for step in try ContentSteps.extremes(of: Self.stepCardSteps(compact: true), kind: .stepCardCompact) {
            for size in [SnapshotTextSize.ax3, .ax5] {
                try expectNoWordBreaks(title: step, level: nil, size: size, kind: .stepCardCompact)
            }
        }
    }

    @Test("03 §8 a rendered detailed StepCard title breaks between words at AX3 and AX5 on 375 pt, with either tag")
    func aRenderedDetailedTitleBreaksBetweenWords() throws {
        for step in try ContentSteps.extremes(of: Self.stepCardSteps(compact: false), kind: .stepCardDetailed) {
            for size in [SnapshotTextSize.ax3, .ax5] {
                for level in StepLevel.allCases {
                    try expectNoWordBreaks(title: step, level: level, size: size, kind: .stepCardDetailed)
                }
            }
        }
    }

    // Positive control: the scan counts lines of title ink, so it sees three lines when three are drawn.
    @Test func theLineCountSeesAsManyLinesAsAreDrawn() throws {
        let three = VStack(alignment: .leading, spacing: 0) {
            UsoolText(verbatim: "First line", style: .headline)
            UsoolText(verbatim: "Second line", style: .headline)
            UsoolText(verbatim: "Third line", style: .headline)
        }
        .padding(20)
        let probe = try #require(PixelProbe(three, textSize: .ax3))
        #expect(RenderedTitle.drawnLines(probe) == 3)
    }

    @Test func theTitlesAreRealAndAreNotThePrayerStepOnes() throws {
        let cards = try ContentSteps.all().filter { $0.drawnBy == .stepCard }
        // The same count `StepComponentCountTests` in UsoolFeatures gets from the pack through the renderer's rule.
        #expect(cards.count == 65, "the scan found the steps of the lessons")
        #expect(cards.allSatisfy { $0.lesson != "3.5" }, "lesson 3.5 is drawn by PrayerStep")
    }
}
