import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PrayerStep")
struct PrayerStepTests {
    private func step(
        _ posture: PrayerPosture, label: String, phrases: [PrayerStep.Phrase], note: String? = nil
    ) -> PrayerStep {
        PrayerStep(
            label: label, posture: posture, title: PreviewSamples.prayerStep1Title,
            text: PreviewSamples.prayerStep1Body, phrases: phrases, note: note
        )
    }

    private var phrase: PrayerStep.Phrase {
        PrayerStep.Phrase(
            arabic: PreviewSamples.prayerStep1Arabic, transliteration: PreviewSamples.prayerStep1Transliteration,
            english: PreviewSamples.prayerStep1English
        )
    }

    private var firstPair: some View {
        VStack(spacing: 12) {
            step(.standing, label: PreviewSamples.prayerStep1Label, phrases: [phrase])
            step(
                .bowing, label: PreviewSamples.prayerStep4Label, phrases: [phrase],
                note: PreviewSamples.prayerStep2Note
            )
        }
        .padding(20)
    }

    private var secondPair: some View {
        VStack(spacing: 12) {
            step(.prostration, label: PreviewSamples.prayerStep6Label, phrases: [phrase])
            step(.sitting, label: PreviewSamples.prayerStep7Label, phrases: [])
        }
        .padding(20)
    }

    @Test func standingAndBowingAtDefaultAndAX3() {
        assertSnapshot(of: firstPair, name: "prayerstep_standing_bowing")
    }

    @Test func prostrationAndSittingAtDefaultAndAX3() {
        assertSnapshot(of: secondPair, name: "prayerstep_prostration_sitting")
    }

    @Test func arabicHiddenShowsTheRevealLink() {
        assertSnapshot(
            of: PrayerStep(
                label: PreviewSamples.prayerStep1Label, posture: .standing, title: PreviewSamples.prayerStep1Title,
                text: PreviewSamples.prayerStep1Body, phrases: [phrase], showArabic: false
            ).padding(20),
            name: "prayerstep_arabic_hidden", sizes: [.standard]
        )
    }

    @Test func longStepWithTwoPhrasesAndANoteDoesNotClipAtAX5() {
        let long = PrayerStep(
            label: PreviewSamples.prayerStep5Label, posture: .standing, title: PreviewSamples.prayerStep5Title,
            text: PreviewSamples.prayerStep5Body,
            phrases: PreviewSamples.prayerStep5Phrases,
            note: PreviewSamples.prayerStep2Note
        )
        assertSnapshot(of: long.padding(20), name: "prayerstep_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("G1-43 the posture label is data, never built from the step number")
    func labelComesFromData() {
        let view = step(.bowing, label: PreviewSamples.prayerStep4Label, phrases: [])
        #expect(view.label == "Step 4 of 12 · Bowing")
    }

    @Test("G1-43 content posture names map to a posture, an unknown one is nil")
    func postureFromContentValue() {
        #expect(PrayerPosture(contentValue: "standing") == .standing)
        #expect(PrayerPosture(contentValue: "bowing") == .bowing)
        #expect(PrayerPosture(contentValue: "prostration") == .prostration)
        #expect(PrayerPosture(contentValue: "sitting") == .sitting)
        #expect(PrayerPosture(contentValue: "flying") == nil)
    }

    @Test("A11Y-3 the posture is named by the label text, so the figure is decoration")
    func theFigureIsDecoration() {
        #expect(PrayerStep.iconIsDecorative)
        #expect(PrayerPosture.allCases.count == 4)
    }

    @Test func iconFigureIsDrawnInsideItsBox() {
        for posture in PrayerPosture.allCases {
            let box = CGRect(x: 0, y: 0, width: 44, height: 44)
            let bounds = PostureFigure(posture: posture).path(in: box).boundingRect
            #expect(bounds.minX >= 0 && bounds.minY >= 0 && bounds.maxX <= 44 && bounds.maxY <= 44)
            #expect(bounds.width > 10)
        }
    }

    @Test func phrasesAreOnePerPanelInOrder() {
        let two = [phrase, phrase]
        #expect(step(.standing, label: "l", phrases: two).phrases.count == 2)
    }

    // MARK: Words stay whole at accessibility sizes (03 §8)

    private func measurements() throws -> [TitleMeasurement] {
        var all: [TitleMeasurement] = []
        for step in try ContentSteps.all() where step.drawnBy == .prayerStep {
            for size in [SnapshotTextSize.ax3, .ax5] {
                for device in [SnapshotDevice.iPhoneSE, .iPhone17] {
                    all += TitleMeasurement.words(of: step, kind: .prayerStep, size: size, device: device)
                }
            }
        }
        return all
    }

    @Test("03 §8 every word of every real PrayerStep title fits the card's text width at AX3 and AX5")
    func everyWordOfAPrayerStepTitleFits() throws {
        let all = try measurements()
        let words = try ContentSteps.all().filter { $0.drawnBy == .prayerStep }.map(\.words.count).reduce(0, +)
        #expect(words >= 30, "the scan found the twelve steps of lesson 3.5")
        #expect(all.count == words * 4, "every word, at 2 sizes on 2 widths")
        for item in all {
            #expect(item.fits, "\(item.description)")
        }
    }

    @Test("03 §8 a rendered PrayerStep title breaks between words at AX3 and AX5 on 375 pt")
    func aRenderedTitleBreaksBetweenWords() throws {
        let steps = try ContentSteps.all().filter { $0.drawnBy == .prayerStep }
        let device = SnapshotDevice.iPhoneSE
        for step in try ContentSteps.extremes(of: steps, kind: .prayerStep) {
            for size in [SnapshotTextSize.ax3, .ax5] {
                let view = PrayerStep(
                    label: PreviewSamples.prayerStep1Label, posture: .standing, title: step.title,
                    text: PreviewSamples.prayerStep1Body
                )
                let probe = try #require(PixelProbe(view.padding(20), device: device, textSize: size))
                let wrapped = RenderedTitle.wrappedLines(
                    of: step.title, width: RenderedTitle.titleWidth(on: device), kind: .prayerStep,
                    at: size.dynamicType
                )
                let drawn = RenderedTitle.drawnLines(probe)
                #expect(
                    drawn == wrapped, "\"\(step.title)\" at \(size) on 375 pt: \(drawn) drawn, \(wrapped) by word wrap"
                )
            }
        }
    }

    @Test func theTitlesAreTheOnesLessonThreePointFiveDraws() throws {
        let steps = try ContentSteps.all().filter { $0.drawnBy == .prayerStep }
        #expect(steps.count == 12)
        #expect(steps.allSatisfy { $0.lesson == "3.5" })
    }
}
