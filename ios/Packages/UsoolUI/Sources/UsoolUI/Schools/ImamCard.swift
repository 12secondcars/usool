import SwiftUI
import UsoolDesign

/// One of the four imams: the school chip, the name in Arabic (in the school's colour), the English name, his
/// dates and city, and what he is known for with where his school is followed today. The text comes from the content
/// pack as one string whose paragraphs are separated by new lines; each becomes its own paragraph, with `**bold**`
/// kept (the "Followed today in" lead-in).
public struct ImamCard: View {
    private let school: TagSchool
    private let arabicName: String
    private let name: String
    private let dates: String
    private let text: String

    public init(school: TagSchool, arabicName: String, name: String, dates: String, text: String) {
        self.school = school
        self.arabicName = arabicName
        self.name = name
        self.dates = dates
        self.text = text
    }

    var schoolName: String { school.title }

    var paragraphs: [String] {
        text.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
    }

    public var body: some View {
        Card {
            HStack(alignment: .center, spacing: UsoolSpace.scale[5]) {
                Tag(verbatim: schoolName, variant: .school(school), size: .imam)
                ArabicText(arabicName, style: .s, color: school.colors.solid)
            }
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                UsoolText(verbatim: name, style: .headline)
                UsoolText(verbatim: dates, style: .captionS, weight: .bold, color: UsoolColor.Text.muted)
                ForEach(Array(paragraphs.enumerated()), id: \.offset) { position, paragraph in
                    RichText(
                        paragraph, style: position == 0 ? .bodyXS : .captionS,
                        color: position == 0 ? UsoolColor.Text.body : UsoolColor.Text.secondary
                    )
                }
            }
        }
    }
}

#if DEBUG
#Preview("Hanafi") {
    ImamCard(
        school: .hanafi, arabicName: PreviewSamples.imamArabic, name: PreviewSamples.imamName,
        dates: PreviewSamples.imamDates, text: PreviewSamples.imamText
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Maliki") {
    ImamCard(
        school: .maliki, arabicName: PreviewSamples.imamArabic, name: "Imam name", dates: "Dates · Place",
        text: "A sentence about the imam.\n**Followed today in** Some regions."
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Shafiʿi") {
    ImamCard(
        school: .shafii, arabicName: PreviewSamples.imamArabic, name: "Imam name", dates: "Dates · Place",
        text: "A sentence about the imam.\n**Followed today in** Some regions."
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Hanbali") {
    ImamCard(
        school: .hanbali, arabicName: PreviewSamples.imamArabic, name: "Imam name", dates: "Dates · Place",
        text: "A sentence about the imam.\n**Followed today in** Some regions."
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX5") {
    ScrollView {
        ImamCard(
            school: .hanafi, arabicName: PreviewSamples.imamArabic, name: PreviewSamples.imamName,
            dates: PreviewSamples.imamDates, text: PreviewSamples.imamText
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
