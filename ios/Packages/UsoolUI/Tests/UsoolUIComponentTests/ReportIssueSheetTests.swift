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
        text: String = "", isSending: Bool = false, notice: LocalizedStringResource? = nil,
        onSend: @escaping (String) -> Void = { _ in }, onCancel: @escaping () -> Void = {}
    ) -> ReportIssueSheet {
        ReportIssueSheet(
            lessonTitle: Samples.syntheticLessonTitle, copy: Self.copy, text: .constant(text), isSending: isSending,
            notice: notice, onSend: onSend, onCancel: onCancel
        )
    }

    private func face(text: String = "", sendPressed: Bool = false) -> some View {
        ReportIssueSheetFace(
            lessonTitle: Samples.syntheticLessonTitle, copy: Self.copy, text: text, isSendPressed: sendPressed
        )
    }

    /// The face as the snapshots draw it (`SnapshotRenderer` removes the pixel noise from its height).
    private func snapshotFace(text: String = "", sendPressed: Bool = false) -> some View {
        face(text: text, sendPressed: sendPressed).padding(20)
    }

    // Snapshots (the text field is a stand-in: ImageRenderer cannot draw a TextField)

    @Test func emptyAndWithTextAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: snapshotFace(), name: "reportissuesheet_empty", devices: [.iPhone17, .iPhoneSE])
        assertSnapshot(
            of: snapshotFace(text: Samples.syntheticReportText),
            name: "reportissuesheet_text", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(
            of: snapshotFace(text: Samples.syntheticReportTextAX5), name: "reportissuesheet_text",
            sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: snapshotFace(), name: "reportissuesheet_empty", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func sendPressedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: snapshotFace(text: Samples.syntheticReportText, sendPressed: true),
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

    @Test func noWordBreaksInTheMiddleAtAX5OnTheNarrowWidth() {
        // The rendered sheet, 20 pt around it as in the snapshots, with one slot holding the word under test.
        func copy(
            title: String? = nil, body: String? = nil, privacy: String? = nil, send: String? = nil,
            cancel: String? = nil
        ) -> ReportIssueSheet.Copy {
            ReportIssueSheet.Copy(
                title: Samples.resource(title ?? "x"), message: Samples.resource(body ?? "x"),
                fieldLabel: Samples.resource(Samples.reportPlaceholder),
                privacyNote: Samples.resource(privacy ?? "x"),
                sendTitle: Samples.resource(send ?? "x"), cancelTitle: Samples.resource(cancel ?? "x")
            )
        }
        func sheet(_ copy: ReportIssueSheet.Copy, text: String = "") -> some View {
            ReportIssueSheetFace(
                lessonTitle: Samples.syntheticLessonTitle, copy: copy, text: text, isSendPressed: false
            )
            .padding(20)
        }
        #expect(WordFit.wordsThatBreak(in: Samples.reportTitle) { sheet(copy(title: $0)) }.isEmpty, "title")
        #expect(WordFit.wordsThatBreak(in: Samples.reportBody) { sheet(copy(body: $0)) }.isEmpty, "body")
        #expect(WordFit.wordsThatBreak(in: Samples.reportPrivacy) { sheet(copy(privacy: $0)) }.isEmpty, "privacy")
        #expect(WordFit.wordsThatBreak(in: Samples.reportSend) { sheet(copy(send: $0)) }.isEmpty, "send")
        #expect(WordFit.wordsThatBreak(in: Samples.reportCancel) { sheet(copy(cancel: $0)) }.isEmpty, "cancel")
    }

    @Test func theTypedTextSampleForAX5FitsInTheField() {
        let broken = WordFit.wordsThatBreak(in: Samples.syntheticReportTextAX5) {
            snapshotFace(text: $0)
        }
        #expect(broken.isEmpty, "typed words \(broken)")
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

    // G3-07: sending, and a report that could not be sent

    @Test func whileSendingSendIsDisabledAndDoesNothing() {
        var sent = 0
        let view = sheet(text: "Something looks wrong.", isSending: true, onSend: { _ in sent += 1 })
        #expect(!view.canSend)
        view.triggerSend()
        #expect(sent == 0)
        #expect(ViewProbe(view).button(titled: Samples.reportSend)?.isDisabled == true)
        #expect(ViewProbe(view).button(titled: Samples.reportCancel)?.isDisabled == false)
    }

    @Test func aNoticeShowsAboveTheButtonsOnlyWhenGiven() {
        #expect(!ViewProbe(sheet(text: "x")).texts.contains(Samples.reportFailed))
        let failed = sheet(text: "x", notice: Samples.resource(Samples.reportFailed))
        #expect(ViewProbe(failed).texts.contains(Samples.reportFailed))
        #expect(failed.canSend, "Send is ready again after a failure")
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
        #expect(probe.instanceCount(ofTypeEndingWith: "UsoolUI.TextArea") == 1)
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
