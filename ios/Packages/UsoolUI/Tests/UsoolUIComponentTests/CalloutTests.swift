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
