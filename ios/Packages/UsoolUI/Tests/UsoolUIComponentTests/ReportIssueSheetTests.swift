import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ReportIssueSheet")
struct ReportIssueSheetTests {
    private typealias Samples = PreviewSamples

    private static var copy: ReportIssueSheet.Copy {
        ReportIssueSheet.Copy(
            title: Samples.resource(Samples.reportTitle), message: Samples.resource(Samples.reportBody),
            fieldLabel: Samples.resource(Samples.reportPlaceholder),
            privacyNote: Samples.resource(Samples.reportPrivacy),
            sendTitle: Samples.resource(Samples.reportSend), cancelTitle: Samples.resource(Samples.reportCancel)
        )
    }

    private func sheet(
        text: String = "", onSend: @escaping (String) -> Void = { _ in }, onCancel: @escaping () -> Void = {}
    ) -> ReportIssueSheet {
        ReportIssueSheet(
            lessonTitle: Samples.syntheticLessonTitle, copy: Self.copy, text: .constant(text), onSend: onSend,
            onCancel: onCancel
        )
    }

    private func face(text: String = "", sendPressed: Bool = false) -> some View {
        ReportIssueSheetFace(
            lessonTitle: Samples.syntheticLessonTitle, copy: Self.copy, text: text, isSendPressed: sendPressed
        )
    }

    // Snapshots (the text field is a stand-in: ImageRenderer cannot draw a TextField)

    @Test func emptyAndWithTextAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: face().padding(20), name: "reportissuesheet_empty", devices: [.iPhone17, .iPhoneSE])
        assertSnapshot(
            of: face(text: "The transliteration in the second line looks different from the Arabic.").padding(20),
            name: "reportissuesheet_text", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(
            of: face(text: "The transliteration looks different.").padding(20), name: "reportissuesheet_text",
            sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face().padding(20), name: "reportissuesheet_empty", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func sendPressedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: face(text: "Something looks wrong.", sendPressed: true).padding(20),
            name: "reportissuesheet_pressed", devices: [.iPhone17, .iPhoneSE]
        )
    }

    // The stand-in and the real field are the same height

    @Test func theStandInFieldIsAsTallAsTheRealOne() {
        let real = HostedSize.size(
            of: ReportIssueLayout(lessonTitle: Samples.syntheticLessonTitle, copy: Self.copy) {
                TextArea(label: Samples.reportPlaceholder, placeholder: "", text: .constant(""))
            } actions: { EmptyView() },
            width: 402
        ).height
        let standIn = HostedSize.size(
            of: ReportIssueLayout(lessonTitle: Samples.syntheticLessonTitle, copy: Self.copy) {
                TextAreaFace(
                    label: Samples.reportPlaceholder, placeholder: "", text: .constant(""), isFocused: false,
                    isEnabled: true
                )
            } actions: { EmptyView() },
            width: 402
        ).height
        #expect(abs(real - standIn) <= 1, "real \(real) pt, stand-in \(standIn) pt")
    }

    // No word breaks in the middle

    @Test func theLongestStringsFitWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20
        let width = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * ReportIssueSheetMetrics.padding
        let body = WordFit.widestWord(in: Samples.reportBody, style: .bodyS, textSize: .ax5)
        #expect(body.width <= width, "\(body.word) is \(body.width) pt in \(width) pt")
        let privacy = WordFit.widestWord(in: Samples.reportPrivacy, style: .captionS, textSize: .ax5)
        #expect(privacy.width <= width, "\(privacy.word) is \(privacy.width) pt in \(width) pt")
        let title = WordFit.widestWord(in: Samples.reportTitle, style: .titleS, weight: .bold, textSize: .ax5)
        #expect(title.width <= width, "\(title.word) is \(title.width) pt in \(width) pt")
        let buttons = width - 2 * StateActionMetrics.horizontalPadding
        for action in [Samples.reportSend, Samples.reportCancel] {
            let widest = WordFit.widestWord(in: action, style: .bodyS, weight: .bold, textSize: .ax5)
            #expect(widest.width <= buttons, "\(widest.word) is \(widest.width) pt in \(buttons) pt")
        }
    }

    // What leaves the sheet: the text and nothing else

    @Test func sendHandsOverTheTextOnly() {
        var sent: [String] = []
        sheet(text: "The second line is wrong.", onSend: { sent.append($0) }).triggerSend()
        #expect(sent == ["The second line is wrong."])
    }

    @Test func theTextIsTrimmedOfSurroundingWhitespaceAndNewlines() {
        var sent: [String] = []
        sheet(text: "  wrong spelling \n", onSend: { sent.append($0) }).triggerSend()
        #expect(sent == ["wrong spelling"])
    }

    @Test func sendIsDisabledWhileTheTextIsEmptyOrOnlyWhitespaceAndDoesNothing() {
        var sent = 0
        for text in ["", "   ", "\n\n \t"] {
            let view = sheet(text: text, onSend: { _ in sent += 1 })
            #expect(!view.canSend)
            view.triggerSend()
        }
        #expect(sent == 0)
        #expect(sheet(text: "x").canSend)
    }

    @Test func theDisabledStateReachesTheSendButton() {
        let empty = ViewProbe(sheet(text: ""))
        #expect(empty.button(titled: Samples.reportSend)?.isDisabled == true)
        #expect(empty.button(titled: Samples.reportCancel)?.isDisabled == false)
        let filled = ViewProbe(sheet(text: "Something looks wrong."))
        #expect(filled.button(titled: Samples.reportSend)?.isDisabled == false)
    }

    @Test func cancelRunsOnlyItsClosure() {
        var events: [String] = []
        sheet(text: "x", onSend: { _ in events.append("send") }, onCancel: { events.append("cancel") })
            .triggerCancel()
        #expect(events == ["cancel"])
    }

    @Test func theSheetTakesNoNameEmailOrIdentifierAndHasExactlyOneFreeTextField() {
        // The only inputs are the lesson title to show, the copy, the one text binding and two closures; the
        // closure out takes a single String. Exactly one TextArea sits in the real view.
        let probe = ViewProbe(sheet(text: "x"))
        #expect(probe.typeNames.filter { $0.hasSuffix("UsoolUI.TextArea") }.count == 1)
        #expect(!probe.typeNames.contains { $0.contains("SecureField") })
        #expect(probe.texts.contains(Samples.syntheticLessonTitle))
    }

    @Test func theSheetTellsThePersonWhatIsSentWithApprovedWords() {
        let probe = ViewProbe(sheet(text: "x"))
        #expect(probe.texts.contains(Samples.reportPrivacy))
        #expect(probe.texts.contains(Samples.reportBody))
    }

    // Accessibility

    @Test func theTitleIsAHeader() {
        #expect(ViewProbe(sheet()).hasHeader(containing: Samples.reportTitle))
    }

    @Test func actionsAreAtLeast44PointsTallAndEightPointsApart() {
        for variant in [ReportIssueSheet.sendVariant, ReportIssueSheet.cancelVariant] {
            let height = HostedSize.size(
                of: StateActionButton(
                    action: StateAction(title: Samples.resource(Samples.reportCancel), perform: {}), variant: variant
                ),
                width: 300
            ).height
            #expect(height >= 44, "\(variant) is \(height) pt tall")
        }
        #expect(ReportIssueSheetMetrics.actionSpacing >= 8)
    }

    @Test func textMeetsContrastOnTheCanvas() {
        let canvas = UsoolColor.Surface.canvas
        #expect(Contrast.ratio(ReportIssueSheetMetrics.titleColor, canvas) >= 4.5)
        #expect(Contrast.ratio(ReportIssueSheetMetrics.messageColor, canvas) >= 4.5)
        #expect(Contrast.ratio(ReportIssueSheetMetrics.noteColor, canvas) >= 4.5)
        let send = ReportIssueSheet.sendVariant
        #expect(Contrast.ratio(send.foreground, send.fill ?? canvas) >= 4.5)
    }
}
