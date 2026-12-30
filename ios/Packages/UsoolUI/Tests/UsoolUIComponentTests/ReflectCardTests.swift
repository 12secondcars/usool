import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ReflectCard")
struct ReflectCardTests {
    private let prompt = PreviewSamples.position

    @Test func promptOnlyAtDefaultAndAX3() {
        assertSnapshot(of: ReflectCard(prompt: prompt).padding(20), name: "reflectcard_prompt")
    }

    /// A card whose note field is drawn as plain text. `ImageRenderer` cannot draw the UIKit-hosted `TextField`, so a
    /// snapshot of the real field is a yellow "unavailable" block, the same for every text (see `ReflectNoteMetrics`).
    private func card(note: String) -> some View {
        ReflectCard(prompt: prompt, note: .constant(note)).environment(\.reflectNoteIsDrawnStatically, true).padding(20)
    }

    @Test func withNoteFieldEmpty() {
        assertSnapshot(of: card(note: ""), name: "reflectcard_empty")
    }

    @Test func withNoteFieldFilled() {
        assertSnapshot(of: card(note: "Note text"), name: "reflectcard_filled")
    }

    @Test func twoStackedCardsWithNoteFieldsAreCoveredAtAX3() throws {
        let stack = VStack(spacing: 16) { card(note: ""); card(note: "Note text") }
        let coverage = try #require(FrameCoverage.measure(stack, textSize: .ax3))
        #expect(coverage.isCovered, "\(coverage.description)")
    }

    // The empty field and the filled one must not draw the same image (the real field in a snapshot draws neither).
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func anEmptyNoteFieldAndAFilledOneAreDrawnDifferently(size: SnapshotTextSize) throws {
        let empty = try #require(SnapshotRenderer.render(card(note: ""), textSize: size))
        let filled = try #require(SnapshotRenderer.render(card(note: "Note text"), textSize: size))
        #expect(empty != filled)
    }

    @Test func theNoteFieldIsNotTheUnavailableBlock() throws {
        let probe = try #require(PixelProbe(card(note: "Note text")))
        // The "unavailable" placeholder `ImageRenderer` draws for a hosted view is yellow with a red slash.
        let yellow = probe.points(near: PixelProbe.RGB(red: 255, green: 204, blue: 0), tolerance: 40)
        #expect(yellow.isEmpty, "\(yellow.count) yellow pixels")
    }

    // The real field fills the width of the card, so the stand-in does too.
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func theNoteBoxFillsTheCardsInnerWidth(size: SnapshotTextSize) throws {
        let device = SnapshotDevice.iPhone17
        let probe = try #require(PixelProbe(card(note: "Note text"), device: device, textSize: size))
        // The box is the only pure white in the picture (the card is tinted, the canvas is off-white).
        let white = probe.points(near: PixelProbe.RGB(UsoolColor.Surface.card), tolerance: 0)
        let right = try #require(white.map(\.x).max())
        let innerRight = device.width - 20 - CardVariant.standard.padding
        #expect(right >= innerRight - 2, "the box ends at \(right) pt, the card's inner edge is \(innerRight) pt")
    }

    // The snapshot stand-in must not drift from the real field.
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func theStandInIsTheSameHeightAsTheRealField(size: SnapshotTextSize) {
        let lines = (1...9).map { "Line \($0)" }.joined(separator: "\n")
        for text in ["", "Note text", lines] {
            let real = fittedSize(of: ReflectCard(prompt: prompt, note: .constant(text)), textSize: size).height
            let standIn = ReflectCard(prompt: prompt, note: .constant(text))
                .environment(\.reflectNoteIsDrawnStatically, true)
            let stand = fittedSize(of: standIn, textSize: size).height
            #expect(abs(real - stand) <= 1, "\(text.count) characters at \(size): real \(real), stand-in \(stand)")
        }
    }

    // The placeholder of the real field and of the stand-in are the same colour, Text.muted, and it is readable on the
    // box. The prompt style of a hosted TextField cannot be read from the view tree, so the real field takes its
    // prompt from `ReflectNoteMetrics.placeholder`, the constant the stand-in draws with, and this test pins that.
    @Test func thePlaceholderIsTextMutedAndReadableOnTheBox() {
        #expect(ReflectNoteMetrics.placeholder == UsoolColor.Text.muted)
        #expect(Contrast.ratio(ReflectNoteMetrics.placeholder, UsoolColor.Surface.card) >= 4.5)
    }

    @Test func lockedAtDefaultAndAX3() {
        let view = ReflectCard(prompt: prompt, note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        assertSnapshot(of: view.padding(20), name: "reflectcard_locked")
    }

    @Test func lockedAtAX5OnTheSmallPhone() {
        let view = ReflectCard(prompt: prompt, note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        assertSnapshot(of: view.padding(20), name: "reflectcard_locked", sizes: [.ax5], devices: [.iPhoneSE])
    }

    @Test("G1-41 the locked state never carries the note text")
    func lockedNeverRendersTheNote() {
        let card = ReflectCard(prompt: prompt, note: .constant("Secret note text"), isLocked: true, onUnlock: {})
        #expect(card.state == .locked)
        #expect(card.spokenText.contains("Secret note text") == false)
    }

    @Test func unlockedShowsTheEditor() {
        let card = ReflectCard(prompt: prompt, note: .constant("Note text"))
        #expect(card.state == .editing)
        #expect(ReflectCard(prompt: prompt).state == .promptOnly)
    }

    @Test func unlockButtonRunsItsClosure() {
        var unlocked = false
        let card = ReflectCard(prompt: prompt, note: .constant(""), isLocked: true, onUnlock: { unlocked = true })
        card.unlock()
        #expect(unlocked)
    }
}
