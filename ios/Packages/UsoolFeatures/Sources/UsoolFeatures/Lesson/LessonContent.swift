import Foundation
import UsoolUI

/// The lesson screen's own words, from the app catalog (Content Spec 7.10 and the Face ID reason). The lesson's text
/// comes from the pack, and the renderer's components carry their own.
struct LessonContent {
    let unlockReason: String
    /// The small link under the lesson, and the sheet's title.
    let reportLink: String
    let reportFailed: String
    let reportSent: String
    let report: ReportIssueSheet.Copy
    let guide: GuideContent
    let largeSteps: LargeStepsContent
    let zakat: ZakatContent

    init(copy: AppCopy) {
        unlockReason = copy("permissions.faceID.reason")
        reportLink = copy("report.title")
        reportFailed = copy("report.failed")
        reportSent = copy("report.sent")
        guide = GuideContent(copy: copy)
        largeSteps = LargeStepsContent(copy: copy)
        zakat = ZakatContent(copy: copy)
        report = ReportIssueSheet.Copy(
            title: "\(copy("report.title"))", message: "\(copy("report.body"))",
            fieldLabel: "\(copy("report.placeholder"))", privacyNote: "\(copy("report.privacy"))",
            sendTitle: "\(copy("report.send"))", cancelTitle: "\(copy("report.cancel"))"
        )
    }
}
