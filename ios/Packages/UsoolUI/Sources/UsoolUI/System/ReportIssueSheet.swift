import SwiftUI
import UsoolDesign

enum ReportIssueSheetMetrics {
    static var padding: CGFloat { UsoolSpace.scale[10] }
    static var spacing: CGFloat { UsoolSpace.scale[8] }
    static var textSpacing: CGFloat { UsoolSpace.scale[3] }
    static var actionSpacing: CGFloat { UsoolSpace.scale[6] }
    static let titleColor = UsoolColor.Text.primary
    static let messageColor = UsoolColor.Text.secondary
    static let noteColor = UsoolColor.Text.muted
}

/// The one layout. The live sheet puts a `TextArea` in `field` and live buttons in `actions`; the face puts a static
/// stand-in and fixed-state buttons there.
struct ReportIssueLayout<Field: View, Actions: View>: View {
    let lessonTitle: String
    let copy: ReportIssueSheet.Copy
    var notice: LocalizedStringResource?
    @ViewBuilder let field: Field
    @ViewBuilder let actions: Actions

    var body: some View {
        VStack(alignment: .leading, spacing: ReportIssueSheetMetrics.spacing) {
            VStack(alignment: .leading, spacing: ReportIssueSheetMetrics.textSpacing) {
                UsoolText(
                    verbatim: String(localized: copy.title), style: .titleS, weight: .bold,
                    color: ReportIssueSheetMetrics.titleColor
                )
                .accessibilityAddTraits(.isHeader)
                UsoolText(
                    verbatim: lessonTitle, style: .bodyS, weight: .bold, color: ReportIssueSheetMetrics.messageColor
                )
            }
            UsoolText(
                verbatim: String(localized: copy.message), style: .bodyS, color: ReportIssueSheetMetrics.messageColor,
                lineHeight: .declared
            )
            field
            UsoolText(
                verbatim: String(localized: copy.privacyNote), style: .captionS,
                color: ReportIssueSheetMetrics.noteColor, lineHeight: .declared
            )
            if let notice {
                UsoolText(
                    verbatim: String(localized: notice), style: .bodyS, weight: .semibold,
                    color: ReportIssueSheetMetrics.titleColor, lineHeight: .declared
                )
            }
            VStack(spacing: ReportIssueSheetMetrics.actionSpacing) {
                actions
            }
        }
        .padding(ReportIssueSheetMetrics.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "Report an issue with this lesson": the content of the sheet a screen presents at the end of a lesson. It shows
/// the lesson's title (given by the caller), the approved explanation, one text field (the shared `TextArea`, 500
/// characters) and what is sent, with Send and Cancel.
///
/// What leaves it is one `String`: the trimmed text, through `onSend`. The lesson id, block id, content version and
/// app version belong to the screen and are added where the report is sent; this view never sees them, and it has no
/// name, email, device or user identifier, and no second field. Send is disabled while the text is empty or only
/// spaces, and while `isSending`. A `notice` (the caller's "could not be sent" line, `report.failed`) shows above the
/// buttons. It keeps no state: the text lives in the caller's binding. All copy comes from the caller
/// (Content Spec 7.10).
public struct ReportIssueSheet: View {
    public struct Copy {
        let title: LocalizedStringResource
        let message: LocalizedStringResource
        let fieldLabel: LocalizedStringResource
        let privacyNote: LocalizedStringResource
        let sendTitle: LocalizedStringResource
        let cancelTitle: LocalizedStringResource

        public init(
            title: LocalizedStringResource,
            message: LocalizedStringResource,
            fieldLabel: LocalizedStringResource,
            privacyNote: LocalizedStringResource,
            sendTitle: LocalizedStringResource,
            cancelTitle: LocalizedStringResource
        ) {
            self.title = title
            self.message = message
            self.fieldLabel = fieldLabel
            self.privacyNote = privacyNote
            self.sendTitle = sendTitle
            self.cancelTitle = cancelTitle
        }
    }

    static let sendVariant = UsoolButton.Variant.primary
    static let cancelVariant = UsoolButton.Variant.secondary

    private let lessonTitle: String
    private let copy: Copy
    @Binding private var text: String
    private let isSending: Bool
    private let notice: LocalizedStringResource?
    private let onSend: (String) -> Void
    private let onCancel: () -> Void

    public init(
        lessonTitle: String,
        copy: Copy,
        text: Binding<String>,
        isSending: Bool = false,
        notice: LocalizedStringResource? = nil,
        onSend: @escaping (String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.lessonTitle = lessonTitle
        self.copy = copy
        self._text = text
        self.isSending = isSending
        self.notice = notice
        self.onSend = onSend
        self.onCancel = onCancel
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canSend: Bool { !trimmed.isEmpty && !isSending }

    func triggerSend() {
        guard canSend else { return }
        onSend(trimmed)
    }

    func triggerCancel() { onCancel() }

    public var body: some View {
        ReportIssueLayout(lessonTitle: lessonTitle, copy: copy, notice: notice) {
            TextArea(label: String(localized: copy.fieldLabel), placeholder: "", text: $text)
        } actions: {
            StateActionButton(
                action: StateAction(title: copy.sendTitle, isEnabled: canSend, perform: triggerSend),
                variant: Self.sendVariant, onTrigger: triggerSend
            )
            StateActionButton(
                action: StateAction(title: copy.cancelTitle, perform: triggerCancel), variant: Self.cancelVariant,
                onTrigger: triggerCancel
            )
        }
    }
}

/// The sheet with a static stand-in for the text field and Send in a fixed state (previews and snapshots).
struct ReportIssueSheetFace: View {
    let lessonTitle: String
    let copy: ReportIssueSheet.Copy
    let text: String
    let isSendPressed: Bool

    var body: some View {
        ReportIssueLayout(lessonTitle: lessonTitle, copy: copy) {
            TextAreaFace(
                label: String(localized: copy.fieldLabel), placeholder: "", text: .constant(text), isFocused: false,
                isEnabled: true
            )
        } actions: {
            UsoolButtonBody(
                resource: copy.sendTitle, variant: ReportIssueSheet.sendVariant, isPressed: isSendPressed,
                isEnabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            )
            UsoolButtonBody(
                resource: copy.cancelTitle, variant: ReportIssueSheet.cancelVariant, isPressed: false, isEnabled: true
            )
        }
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private var sampleCopy: ReportIssueSheet.Copy {
    ReportIssueSheet.Copy(
        title: Samples.resource(Samples.reportTitle), message: Samples.resource(Samples.reportBody),
        fieldLabel: Samples.resource(Samples.reportPlaceholder), privacyNote: Samples.resource(Samples.reportPrivacy),
        sendTitle: Samples.resource(Samples.reportSend), cancelTitle: Samples.resource(Samples.reportCancel)
    )
}

private struct ReportIssuePreview: View {
    @State var text: String

    var body: some View {
        ReportIssueSheet(
            lessonTitle: Samples.syntheticLessonTitle, copy: sampleCopy, text: $text, onSend: { _ in }, onCancel: {}
        )
        .background(UsoolColor.Surface.canvas)
    }
}

#Preview("Empty, Send disabled") { ReportIssuePreview(text: "") }

#Preview("With text") { ReportIssuePreview(text: "The second line looks different from the Arabic.") }

#Preview("Send pressed") {
    ReportIssueSheetFace(
        lessonTitle: Samples.syntheticLessonTitle, copy: sampleCopy, text: "Something looks wrong.",
        isSendPressed: true
    )
    .background(UsoolColor.Surface.canvas)
}

#Preview("With text, AX3") {
    ScrollView { ReportIssuePreview(text: "Something looks wrong.") }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("With text, AX5") {
    ScrollView { ReportIssuePreview(text: "Something looks wrong.") }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
