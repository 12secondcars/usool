import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ArabicText")
struct ArabicTextTests {
    @Test func everyStyleAtDefaultAndAX3() {
        let view = VStack(alignment: .trailing, spacing: 12) {
            ArabicText(PreviewSamples.asr, style: .l)
            ArabicText(PreviewSamples.bismillah, style: .m)
            ArabicText(PreviewSamples.takbir, style: .s)
            ArabicText(PreviewSamples.bismillah, style: .quran)
        }
        .padding(20)
        assertSnapshot(of: view, name: "arabictext_styles")
    }

    @Test func longQuranTextWrapsWithoutClippingAtAX5() {
        assertSnapshot(
            of: ArabicText(PreviewSamples.longVerses, style: .quran).padding(20),
            name: "arabictext_quran_long",
            sizes: [.standard, .ax3, .ax5]
        )
    }

    @Test func longQuranTextOnTheSmallPhoneAtAX5() {
        assertSnapshot(
            of: ArabicText(PreviewSamples.longVerses, style: .quran).padding(20),
            name: "arabictext_quran_long",
            sizes: [.ax5],
            devices: [.iPhoneSE]
        )
    }

    @Test func centredVariantForTheOpeningAndWelcome() {
        assertSnapshot(
            of: ArabicText(PreviewSamples.bismillah, style: .l, isCentered: true).padding(20),
            name: "arabictext_centered",
            sizes: [.standard]
        )
    }

    @Test func hiddenRendersNothing() {
        let visible = ArabicText(PreviewSamples.takbir, style: .m)
        let hidden = ArabicText(PreviewSamples.takbir, style: .m, isHidden: true)
        #expect(!visible.isHidden)
        #expect(hidden.isHidden)
        // A hidden ArabicText builds no content, so the padding around it is no subview for the renderer's pixel
        // snapping to measure; the 40 pt minimum height is the padding's own 2 x 20 and draws the same blank canvas.
        assertSnapshot(of: hidden.padding(20).frame(minHeight: 40), name: "arabictext_hidden", sizes: [.standard])
    }

    @Test func textIsTaggedForTheArabicVoice() throws {
        let attributed = ArabicText.attributed(PreviewSamples.bismillah)
        #expect(String(attributed.characters) == PreviewSamples.bismillah)
        var tagged = 0
        for run in attributed.runs {
            #expect(run.speechLanguage == "ar")
            tagged += 1
        }
        #expect(tagged >= 1)
    }

    @Test func theRunCarriesUIKitsSpeechLanguageKey() {
        #expect(SpeechLanguageAttribute.name == "UIAccessibilitySpeechAttributeLanguage")
        #expect(ArabicText.speechLanguage == "ar")
    }

    @Test func rightToLeftIsSetOnTheViewOnly() {
        #expect(ArabicText.layoutDirection == .rightToLeft)
    }

    @Test func extraLineSpacingComesFromTheToken() {
        #expect(ArabicText(PreviewSamples.asr, style: .quran).baseLineSpacing == UsoolFont.arabicLineSpacing(.quran))
        #expect(UsoolFont.arabicLineSpacing(.quran) > UsoolFont.arabicLineSpacing(.m))
    }
}
