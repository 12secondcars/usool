import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NextLessonButton")
struct NextLessonButtonTests {
    private var gallery: some View {
        VStack(spacing: 20) {
            NextLessonButton(.next(title: "Ghusl, the ritual bath"), onContinue: {})
            NextLessonButton(.checkIn, onContinue: {})
            NextLessonButton(.endOfPath, previousTitle: "Family, kin and neighbors", onContinue: {}, onPrevious: {})
        }
        .padding(22)
    }

    @Test func allThreeStatesAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "nextlessonbutton_states")
    }

    @Test func longTitleWrapsWithoutClippingAtAX5() {
        let button = NextLessonButton(
            .next(title: "Trusting God when things are hard and you feel alone"),
            previousTitle: "Family, kin and neighbors", onContinue: {}
        )
        assertSnapshot(
            of: button.padding(22), name: "nextlessonbutton_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func nextStateNamesTheLesson() {
        let button = NextLessonButton(.next(title: "Ghusl, the ritual bath"), onContinue: {})
        #expect(button.title == "Next: Ghusl, the ritual bath")
    }

    @Test func checkInState() {
        #expect(NextLessonButton(.checkIn, onContinue: {}).title == "Check your understanding")
    }

    @Test func endOfPathState() {
        #expect(NextLessonButton(.endOfPath, onContinue: {}).title == "Stage complete: back to the path")
    }

    @Test func previousLinkOnlyWhenThereIsAPreviousLesson() {
        #expect(NextLessonButton(.checkIn, onContinue: {}).previousText == nil)
        let withPrevious = NextLessonButton(.checkIn, previousTitle: "Family, kin and neighbors", onContinue: {})
        #expect(withPrevious.previousText == "Previous: Family, kin and neighbors")
    }

    @Test func tappingTheButtonFiresContinueOnly() {
        var continued = 0
        var wentBack = 0
        let button = NextLessonButton(
            .checkIn, previousTitle: "Earlier", onContinue: { continued += 1 }, onPrevious: { wentBack += 1 }
        )
        button.continueTapped()
        #expect(continued == 1 && wentBack == 0)
    }

    @Test func tappingThePreviousLinkFiresPreviousOnly() {
        var continued = 0
        var wentBack = 0
        let button = NextLessonButton(
            .checkIn, previousTitle: "Earlier", onContinue: { continued += 1 }, onPrevious: { wentBack += 1 }
        )
        button.previousTapped()
        #expect(continued == 0 && wentBack == 1)
    }

    @Test func buttonIsThePrimaryPillAndTheLinkHas44Points() {
        #expect(UsoolButton.Variant.primary.height >= 44)
        #expect(InlineLinkButton.minimumHeight >= 44)
    }
}
