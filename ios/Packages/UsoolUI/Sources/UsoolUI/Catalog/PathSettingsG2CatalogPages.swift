#if DEBUG
import SwiftUI
import UsoolDesign

/// The rows as a stage lists them: the first lessons of stage 3 from the content pack, in each state.
struct LessonRowCatalogPage: View {
    private let stage = PathSample.stage3

    private func row(_ index: Int, _ state: LessonRow.State, tag: Bool) -> LessonRow {
        LessonRow(
            title: stage.lessons[index].title, position: index + 1, of: stage.lessonCount, state: state,
            essentialLabel: tag ? PathSample.essentialLabel : nil, action: {}
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            row(0, .done, tag: false)
            row(1, .done, tag: true)
            row(2, .current, tag: true)
            row(3, .notStarted, tag: true)
        }
        LessonRow(
            title: PathSample.longestLesson.title, position: PathSample.longestLesson.position,
            of: PathSample.longestLesson.stageLessonCount,
            state: .notStarted,
            essentialLabel: PathSample.essentialLabel, action: {}
        )
        VStack(spacing: 0) {
            row(1, .done, tag: true)
            row(3, .notStarted, tag: false)
        }
        .disabled(true)
    }
}

private struct StageAccordionCatalogRows: View {
    let stage: PathSampleStage
    let states: [LessonRow.State]

    var body: some View {
        ForEach(Array(stage.lessons.enumerated()), id: \.offset) { index, lesson in
            LessonRow(
                title: lesson.title, position: index + 1, of: stage.lessonCount, state: states[index],
                essentialLabel: lesson.isEssential ? PathSample.essentialLabel : nil, action: {}
            )
        }
    }
}

/// The accordion holds no state, so the page keeps what a screen would: which stages are open (all, to begin with).
struct StageAccordionCatalogPage: View {
    @State private var completeOpen = true
    @State private var partialOpen = true
    @State private var noneOpen = false

    private func accordion(
        _ stage: PathSampleStage, badge: StageBadge, done: Int, isExpanded: Binding<Bool>, states: [LessonRow.State]
    ) -> some View {
        StageAccordion(
            number: stage.number, badge: badge, dimensionLabel: stage.dimensionLabel, title: stage.title,
            doneCount: done, lessonCount: stage.lessonCount, about: stage.about, isExpanded: isExpanded.wrappedValue,
            onExpandedChange: { isExpanded.wrappedValue = $0 },
            lessons: { StageAccordionCatalogRows(stage: stage, states: states) }
        )
    }

    var body: some View {
        accordion(
            PathSample.stage1, badge: .complete, done: PathSample.stage1.lessonCount, isExpanded: $completeOpen,
            states: [.done, .done, .done, .done]
        )
        accordion(
            PathSample.stage3, badge: .partial, done: 2, isExpanded: $partialOpen,
            states: [.done, .done, .current, .notStarted]
        )
        accordion(
            PathSample.stage3, badge: .none, done: 0, isExpanded: $noneOpen,
            states: [.notStarted, .notStarted, .notStarted, .notStarted]
        )
    }
}

/// The filter holds no selection, so the page keeps one the way the screen will (the user's school, to begin with).
struct SchoolFilterCatalogPage: View {
    @State private var selection = SchoolFilterChoice.maliki

    private let labels = SchoolFilter.Labels(
        all: SchoolFilterSample.all, hanafi: SchoolFilterSample.hanafi, maliki: SchoolFilterSample.maliki,
        shafii: SchoolFilterSample.shafii, hanbali: SchoolFilterSample.hanbali
    )

    var body: some View {
        SchoolFilter(
            labels: labels, selection: selection, accessibilityLabel: SchoolFilterSample.groupLabel,
            onSelect: { selection = $0 }
        )
        SchoolFilter(
            labels: labels, selection: .hanafi, accessibilityLabel: SchoolFilterSample.groupLabel, isEnabled: false,
            onSelect: { _ in }
        )
    }
}

/// The list holds no values, so the page keeps the two switches the way a screen keeps its settings.
struct SettingsListCatalogPage: View {
    @State private var showArabic = true
    @State private var shareUsage = false
    @State private var lockNotes = false

    private typealias Text = SettingsSample

    private var interactive: [SettingsSection] {
        [
            SettingsSection(
                id: "learning", header: Text.sectionLearning,
                rows: [
                    SettingsRow(
                        id: "arabic", title: Text.showArabic,
                        kind: .toggle(isOn: showArabic, onChange: { showArabic = $0 })
                    ),
                ]
            ),
            SettingsSection(
                id: "privacy", header: Text.sectionPrivacy, footer: Text.shareUsageFooter,
                rows: [
                    SettingsRow(
                        id: "usage", title: Text.shareUsage,
                        kind: .toggle(isOn: shareUsage, onChange: { shareUsage = $0 })
                    ),
                ]
            ),
            SettingsSection(
                id: "lock", footer: Text.lockNotesFooter,
                rows: [
                    SettingsRow(
                        id: "lock", title: Text.lockNotes,
                        kind: .toggle(isOn: lockNotes, onChange: { lockNotes = $0 })
                    ),
                ]
            ),
        ]
    }

    var body: some View {
        SettingsList(sections: interactive)
        SettingsList.sample(["prayer", "learning"])
        SettingsList.sample(["data", "about"])
        SettingsList(
            sections: [
                SettingsSection(
                    id: "disabled", header: Text.sectionLearning,
                    rows: [
                        SettingsRow(
                            id: "a", title: Text.showArabic, kind: .toggle(isOn: true, onChange: { _ in }),
                            isEnabled: false
                        ),
                        SettingsRow(
                            id: "b", title: Text.schoolOfLaw,
                            kind: .navigation(value: Text.schoolOfLawValue, action: {}), isEnabled: false
                        ),
                    ]
                ),
            ]
        )
    }
}
#endif
