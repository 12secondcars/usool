import SwiftUI
import UsoolDesign

/// Kicker ("Stage 1 · Foundations · Lesson 3 of 4"), title and meta ("7 min read · Essential"). Every value,
/// including the lesson count, is a parameter: nothing here knows the content.
public struct LessonHeader: View {
    static var titleTraits: AccessibilityTraits { .isHeader }

    private let stageNumber: Int
    private let stageTitle: String
    private let lessonNumber: Int
    private let lessonCount: Int
    private let title: String
    private let readMinutes: Int
    private let isEssential: Bool

    public init(
        stageNumber: Int,
        stageTitle: String,
        lessonNumber: Int,
        lessonCount: Int,
        title: String,
        readMinutes: Int,
        isEssential: Bool
    ) {
        self.stageNumber = stageNumber
        self.stageTitle = stageTitle
        self.lessonNumber = lessonNumber
        self.lessonCount = lessonCount
        self.title = title
        self.readMinutes = readMinutes
        self.isEssential = isEssential
    }

    var kicker: String {
        Self.kicker(
            stageNumber: stageNumber, stageTitle: stageTitle, lessonNumber: lessonNumber, lessonCount: lessonCount
        )
    }

    /// The kicker on its own, for a lesson drawn under a compact bar (`BackHeader`) instead of this header.
    public static func kicker(stageNumber: Int, stageTitle: String, lessonNumber: Int, lessonCount: Int) -> String {
        String(
            localized: "Stage \(stageNumber) · \(stageTitle) · Lesson \(lessonNumber) of \(lessonCount)",
            bundle: .module
        )
    }

    var meta: String {
        isEssential
            ? String(localized: "\(readMinutes) min read · Essential", bundle: .module)
            : String(localized: "\(readMinutes) min read", bundle: .module)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: title, style: .titleL, lineHeight: .declared)
                .accessibilityAddTraits(Self.titleTraits)
                .accessibilityHeading(.h1)
            UsoolText(verbatim: meta, style: .caption, color: UsoolColor.Text.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

#Preview("Essential") {
    LessonHeader(
        stageNumber: 1, stageTitle: "Foundations", lessonNumber: 3, lessonCount: 4,
        title: "The three dimensions of Islam", readMinutes: 7, isEssential: true
    )
    .padding(22)
    .background(UsoolColor.Brand.white)
}

#Preview("Not essential") {
    LessonHeader(
        stageNumber: 3, stageTitle: "Worship", lessonNumber: 1, lessonCount: 9,
        title: "Why we pray", readMinutes: 5, isEssential: false
    )
    .padding(22)
    .background(UsoolColor.Brand.white)
}

#Preview("Long title, AX3") {
    ScrollView {
        LessonHeader(
            stageNumber: 5, stageTitle: "Living as a Muslim", lessonNumber: 12, lessonCount: 14,
            title: "Trusting God when things are hard and you feel alone", readMinutes: 12, isEssential: true
        )
        .padding(22)
    }
    .background(UsoolColor.Brand.white)
    .dynamicTypeSize(.accessibility3)
}
