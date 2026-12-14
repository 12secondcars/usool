import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("LessonCompleteToast")
struct LessonCompleteToastTests {
    private static let longMessage = "Lesson complete. Well done, and may God accept it from you."

    private var variants: some View {
        VStack(spacing: UsoolSpace.scale[6]) {
            LessonCompleteToast()
            LessonCompleteToast(message: Self.longMessage)
        }
        .padding(22)
    }

    // Snapshots

    @Test func defaultAndLongCopyAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants, name: "lessoncompletetoast_variants", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(
            of: variants, name: "lessoncompletetoast_variants", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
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

    @Test func theToastIsAnnouncedWithItsOwnCopy() {
        #expect(LessonCompleteToast().announcement == "Lesson complete")
        #expect(LessonCompleteToast(message: Self.longMessage).announcement == Self.longMessage)
    }

    @Test func theToastIsOneStaticTextElementWithTheSameCopy() {
        #expect(LessonCompleteToast().spokenLabel == "Lesson complete")
        #expect(LessonCompleteToast.traits.contains(.isStaticText))
    }

    // Design and copy

    @Test func theCopyHasNoEmDashAndNoGuiltOrStreakWording() {
        let copy = (LessonCompleteToast().announcement + " " + Self.longMessage).lowercased()
        #expect(!copy.contains("\u{2014}"))
        #expect(!copy.contains("streak"))
        #expect(!copy.contains("missed"))
    }

    @Test func textAndTickMeetContrast() {
        #expect(Contrast.ratio(LessonCompleteToast.textColor, LessonCompleteToast.fillColor) >= 4.5)
        // The tick is a graphic, so the 3 to 1 rule for non-text applies.
        #expect(Contrast.ratio(LessonCompleteToast.tickColor, LessonCompleteToast.tickFillColor) >= 3)
    }
}
