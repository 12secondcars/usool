import Accessibility
import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("LessonCompleteToast")
struct LessonCompleteToastTests {
    /// The toast's text comes from the caller. These two words are only a sample; no approved key exists yet.
    private static let message = "Lesson complete"

    private var toast: some View {
        LessonCompleteToast(message: Self.message).padding(22)
    }

    // Snapshots

    @Test func atDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: toast, name: "lessoncompletetoast_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: toast, name: "lessoncompletetoast_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // Behaviour: Reduce Motion (QA §4.4, 03 §6)

    @Test func withReduceMotionOffTheToastSlidesAndFadesIn() {
        #expect(LessonCompleteToast.appearance(reduceMotion: false) == .slideAndFade)
        #expect(LessonCompleteToast.animation(reduceMotion: false) != nil)
    }

    @Test func withReduceMotionOnTheToastAppearsInstantlyWithNoMovement() {
        #expect(LessonCompleteToast.appearance(reduceMotion: true) == .instant)
        #expect(LessonCompleteToast.animation(reduceMotion: true) == nil)
    }

    // Accessibility

    @Test func theToastIsAnnouncedWithTheCallersCopy() {
        #expect(String(LessonCompleteToast(message: Self.message).announcement.characters) == Self.message)
        #expect(String(LessonCompleteToast(message: "Another line").announcement.characters) == "Another line")
    }

    // A finished lesson should be heard even if VoiceOver is mid-sentence.
    @Test func theAnnouncementIsHighPriority() {
        let announcement = LessonCompleteToast(message: Self.message).announcement
        #expect(announcement.accessibilitySpeechAnnouncementPriority == .high)
    }

    @Test func theToastIsOneStaticTextElementWithTheCallersCopy() {
        #expect(LessonCompleteToast(message: Self.message).spokenLabel == Self.message)
        #expect(LessonCompleteToast.traits.contains(.isStaticText))
    }

    // At accessibility sizes the tick sits above the text (03 §8); at regular sizes it sits beside it.
    @Test func theTickStacksAboveTheTextAtAccessibilitySizesAndBesideItOtherwise() throws {
        func rows(_ size: SnapshotTextSize) throws -> (tickBottom: Int, textTop: Int) {
            let drawn = try #require(RenderedPixels(of: LessonCompleteToast(message: Self.message), textSize: size))
            let gold = RenderedPixels.Colour(UsoolColor.Brand.gold)
            let white = RenderedPixels.Colour(UsoolColor.Text.onDark)
            let tickRows = (0..<drawn.pixels.height).filter { row in
                (0..<drawn.pixels.width).contains { drawn.colour(column: $0, row: row).distance(to: gold) <= 4 }
            }
            let textRows = (0..<drawn.pixels.height).filter { row in
                (0..<drawn.pixels.width).contains { drawn.colour(column: $0, row: row).distance(to: white) <= 4 }
            }
            return (try #require(tickRows.max()), try #require(textRows.min()))
        }
        let regular = try rows(.standard)
        #expect(
            regular.textTop < regular.tickBottom,
            "beside: text starts at \(regular.textTop), tick ends at \(regular.tickBottom)"
        )
        let large = try rows(.ax3)
        #expect(
            large.textTop > large.tickBottom,
            "stacked: text starts at \(large.textTop), tick ends at \(large.tickBottom)"
        )
    }

    // Design, read from what is drawn

    @Test func textAndTickMeetContrast() throws {
        let drawn = try #require(RenderedPixels(of: LessonCompleteToast(message: Self.message)))
        let fill = drawn.colour(left: 4, top: drawn.heightInPoints / 2)
        #expect(fill.distance(to: .init(UsoolColor.Brand.black)) <= 2, "the pill is black: \(fill)")
        let text = drawn.nearest(
            to: .init(UsoolColor.Text.onDark),
            in: CGRect(x: 52, y: 8, width: drawn.widthInPoints - 60, height: drawn.heightInPoints - 16)
        )
        #expect(text.contrast(with: fill) >= 4.5, "text \(text) on \(fill)")
        // The tick is a graphic: 3 to 1 for non-text. Its disc is gold and its mark is the dark green.
        let disc = drawn.nearest(to: .init(UsoolColor.Brand.gold), in: CGRect(x: 16, y: 10, width: 30, height: 30))
        let mark = drawn.nearest(to: .init(UsoolColor.Green.s900), in: CGRect(x: 16, y: 10, width: 30, height: 30))
        #expect(disc.distance(to: .init(UsoolColor.Brand.gold)) <= 2, "disc \(disc)")
        #expect(mark.distance(to: .init(UsoolColor.Green.s900)) <= 4, "mark \(mark)")
        #expect(mark.contrast(with: disc) >= 3)
    }
}
