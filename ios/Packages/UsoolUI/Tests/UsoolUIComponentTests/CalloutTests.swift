import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("Callout")
struct CalloutTests {
    private var gallery: some View {
        VStack(spacing: 12) {
            Callout("A short remark that sits inside a lesson.")
            Callout("This is a learning aid, not a ruling. **Ask a teacher about your own situation.**", tone: .aid)
            Callout("This is a learning aid, not a ruling.", tone: .aid, action: {})
        }
        .padding(20)
    }

    @Test func noteAndLearningAidAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "callout_variants")
    }

    @Test func wrapsWithoutClippingAtAX5() {
        assertSnapshot(of: gallery, name: "callout_variants", sizes: [.ax5])
    }

    @Test func bothTonesExist() {
        #expect(Callout.Tone.allCases == [.note, .aid])
        #expect(Callout.Tone.note.cornerRadius != Callout.Tone.aid.cornerRadius)
    }

    @Test func textMeetsContrastOnTheGoldTint() {
        #expect(Contrast.ratio(UsoolColor.Gold.s900, Callout.fill) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Gold.s700, Callout.fill) >= 4.5)
    }

    @Test func aTappableCalloutHasA44PointTarget() {
        #expect(Callout.minimumTappableHeight >= 44)
    }
}

/// A titled callout (H-64 (b), Josh, 1 Jan 2027): `Lesson.dc.html` draws "THE STORY" as a green kicker inside the
/// box, over body-size text, where the renderer had drawn the title as a heading above a small note.
@MainActor
@Suite("Callout, titled")
struct CalloutTitledTests {
    private let titled = Callout("A short story that opens a lesson, in the body size.", title: "The story")

    @Test func theTitledCalloutAtDefaultAndAX3() {
        assertSnapshot(of: titled.padding(20), name: "callout_titled")
    }

    @Test func theTitledCalloutWrapsAtAX5() {
        assertSnapshot(of: titled.padding(20), name: "callout_titled", sizes: [.ax5])
    }

    @Test func theTitleIsAGreenKickerInsideTheBoxAboveTheText() throws {
        let probe = try #require(PixelProbe(titled))
        let box = try #require(probe.box(of: .init(Callout.fill), tolerance: 2), "no box drawn")
        let kicker = try #require(probe.box(of: .init(UsoolColor.Green.s700), tolerance: 30), "no green title")
        let text = try #require(probe.box(of: .init(UsoolColor.Text.primary), tolerance: 30), "no body text")
        #expect(box.contains(kicker) && box.contains(text), "box \(box), title \(kicker), text \(text)")
        #expect(kicker.maxY <= text.minY, "the title \(kicker) is not above the text \(text)")
        // Control: the untitled note draws no green, and its text is the note's gold.
        let note = try #require(PixelProbe(Callout("A short story that opens a lesson, in the body size.")))
        #expect(note.box(of: .init(UsoolColor.Green.s700), tolerance: 30) == nil, "green without a title")
    }

    @Test func theTitleAndTextMeetContrastOnTheTint() {
        #expect(Contrast.ratio(UsoolColor.Green.s700, Callout.fill) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.primary, Callout.fill) >= 4.5)
    }
}
