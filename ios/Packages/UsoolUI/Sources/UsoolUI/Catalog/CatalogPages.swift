#if DEBUG
import SwiftUI
import UsoolDesign

struct TextCatalogPage: View {
    var body: some View {
        ForEach(UsoolFont.Style.allCases, id: \.self) { style in
            UsoolText(verbatim: "\(style) sample text", style: style)
        }
    }
}

struct ArabicCatalogPage: View {
    var body: some View {
        ArabicText(PreviewSamples.asr, style: .l)
        ArabicText(PreviewSamples.bismillah, style: .m)
        ArabicText(PreviewSamples.takbir, style: .s)
        ArabicText(PreviewSamples.longVerses, style: .quran)
        ArabicText(PreviewSamples.bismillah, style: .l, isCentered: true)
        ArabicText(PreviewSamples.takbir, style: .m, isHidden: true)
    }
}

struct ButtonCatalogPage: View {
    @State private var taps = 0

    var body: some View {
        UsoolButton("Count a tap", action: { taps += 1 })
        UsoolText(verbatim: "Taps: \(taps)", style: .bodyS, color: UsoolColor.Text.primary)
            .accessibilityIdentifier("buttonTapCount")
        UsoolButton("Blocked action", isEnabled: false, action: { taps += 1 })
        UsoolButton("Secondary action", variant: .secondary, action: {})
        UsoolButton("Ghost link", variant: .ghost, action: {})
        UsoolButton("On dark action", variant: .onDark, action: {})
            .padding(UsoolSpace.scale[6])
            .background(UsoolColor.Brand.black)
    }
}

struct IconButtonCatalogPage: View {
    var body: some View {
        HStack(spacing: UsoolSpace.scale[4]) {
            IconButton(systemName: "questionmark.circle", accessibilityLabel: "Replay the app tour", action: {})
            IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
            IconButton(systemName: "chevron.left", accessibilityLabel: "Back to the path", style: .muted, action: {})
            IconButton(systemName: "xmark", accessibilityLabel: "Close", isEnabled: false, action: {})
        }
    }
}

struct CardCatalogPage: View {
    var body: some View {
        ForEach(CardVariant.allCases, id: \.self) { variant in
            let onDark = variant == .feature
            Card(variant) {
                UsoolText(
                    verbatim: "\(variant) card", style: .headline,
                    color: onDark ? UsoolColor.Text.onDark : UsoolColor.Text.primary
                )
                UsoolText(
                    verbatim: "One idea per card.", style: .bodyS,
                    color: onDark ? UsoolColor.Text.onDarkMuted : UsoolColor.Text.secondary
                )
            }
        }
    }
}

struct TagCatalogPage: View {
    var body: some View {
        Tag("Essential", variant: .essential)
        Tag("Recommended", variant: .recommended)
        Tag("Hanafi", variant: .school(.hanafi))
        Tag("Maliki", variant: .school(.maliki))
        Tag("Shafiʿi", variant: .school(.shafii))
        Tag("Hanbali", variant: .school(.hanbali))
        Tag("Not sure yet", variant: .school(.unsure))
        Tag("4 units", variant: .neutral)
    }
}

struct ProgressCatalogPage: View {
    var body: some View {
        ProgressBar(value: 0, accessibilityLabel: "Empty")
        ProgressBar(value: 0.27, accessibilityLabel: "Stage progress")
        ProgressBar(value: 0.6, style: .gold, thickness: .regular, accessibilityLabel: "Islam")
        ProgressBar(value: 1, thickness: .regular, accessibilityLabel: "Complete")
        ProgressBar(value: 2, accessibilityLabel: "Over range, clamped")
    }
}

struct TabBarCatalogPage: View {
    @State private var selection = UsoolTab.today

    var body: some View {
        UsoolTabBar(selection: selection, onSelect: { selection = $0 })
            .accessibilityIdentifier("interactiveTabBar")
        ForEach(UsoolTab.allCases) { tab in
            UsoolTabBar(selection: tab, onSelect: { _ in })
        }
    }
}

struct ScreenHeaderCatalogPage: View {
    var body: some View {
        ScreenHeader(greeting: "Assalamu alaykum · 19 Jumada al-Thani", title: "Today") {
            IconButton(systemName: "questionmark.circle", accessibilityLabel: "Replay the app tour", action: {})
            IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
        }
        ScreenHeader(title: "Your path")
    }
}

struct LessonHeaderCatalogPage: View {
    var body: some View {
        LessonHeader(
            stageNumber: 1, stageTitle: "Foundations", lessonNumber: 3, lessonCount: 4,
            title: "The three dimensions of Islam", readMinutes: 7, isEssential: true
        )
        LessonHeader(
            stageNumber: 3, stageTitle: "Worship", lessonNumber: 1, lessonCount: 9,
            title: "Why we pray", readMinutes: 5, isEssential: false
        )
    }
}

struct LessonTopBarCatalogPage: View {
    @State private var backTaps = 0

    var body: some View {
        LessonTopBar(position: 3, count: 4, onBack: { backTaps += 1 })
        UsoolText(verbatim: "Back taps: \(backTaps)", style: .bodyS, color: UsoolColor.Text.primary)
        LessonTopBar(position: 1, count: 8, onBack: {})
    }
}

struct UsoolDividerCatalogPage: View {
    var body: some View {
        UsoolText(verbatim: "Above the divider", style: .body)
        UsoolDivider()
        UsoolText(verbatim: "Below the divider", style: .body)
    }
}

struct DataTableCatalogPage: View {
    var body: some View {
        DataTable(
            columns: ["Prayer", "Units", "First two", "Sittings"],
            rows: [["Fajr", "2", "Cell text", "Cell text"], ["Dhuhr", "4", "Cell text", "Cell text"]]
        )
        DataTable(
            columns: ["Generally", "Animals"],
            rows: [["Permitted", "Cell text"], ["Forbidden", "Cell text"]]
        )
    }
}

struct ReflectCardCatalogPage: View {
    @State private var note = ""
    @State private var unlocks = 0

    var body: some View {
        ReflectCard(prompt: PreviewSamples.position)
        ReflectCard(prompt: PreviewSamples.position, note: $note)
        ReflectCard(prompt: PreviewSamples.position, note: $note, isLocked: true, onUnlock: { unlocks += 1 })
        UsoolText(verbatim: "Unlock taps: \(unlocks)", style: .bodyS, color: UsoolColor.Text.primary)
    }
}

struct SchoolDiffCardCatalogPage: View {
    private let rows = [
        SchoolDiffRow(schools: [.hanafi], text: PreviewSamples.position),
        SchoolDiffRow(schools: [.maliki], text: PreviewSamples.position),
        SchoolDiffRow(schools: [.shafii, .hanbali], text: PreviewSamples.position),
    ]

    var body: some View {
        SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: rows, userSchool: nil)
        SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: rows, userSchool: .maliki)
        SchoolDiffCard(heading: "Heading text", topic: "Topic text", rows: rows, userSchool: .shafii)
    }
}

struct SchoolFooterCatalogPage: View {
    var body: some View {
        SchoolFooter(PreviewSamples.schoolFooter)
    }
}
#endif
