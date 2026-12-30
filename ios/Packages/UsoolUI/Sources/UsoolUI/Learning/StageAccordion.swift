import SwiftUI
import UsoolDesign

/// One stage of the Path: a badge, the dimension label, the stage title, "n of m done", the "about" text, a progress
/// bar and the stage's lesson rows. The header is a button that opens and closes the rest.
///
/// Built on `DisclosureGroup` with a `DisclosureGroupStyle` drawn from tokens (the SDK has both from iOS 16; the
/// default style cannot match the frame's card). The style draws the header as one button that carries the label,
/// the value (done count, badge words, expanded or collapsed) and the button trait, because a custom style does not
/// get the system's expanded state for free.
///
/// The component holds no state. Whether the stage is open belongs to the screen (it keeps all seven, may persist
/// them, and must not lose them when a row is recycled), so it comes in as `isExpanded` and a change goes out through
/// `onExpandedChange`, like every other control here (`ChipGroup`'s selection and `onSelect`). Expanded is the
/// screen's default (PRD §6.4: all stages open).
///
/// The badge, the done count and the lesson count come from the caller. The bar is the ratio of the two counts as
/// drawn, not a progress rule.
public struct StageAccordion<Lessons: View>: View {
    static var cornerRadius: CGFloat { UsoolRadius.xl }

    private let number: Int
    private let badge: StageBadge
    private let dimensionLabel: String
    private let title: String
    private let doneCount: Int
    private let lessonCount: Int
    private let about: String
    private let isExpanded: Bool
    private let onExpandedChange: (Bool) -> Void
    private let lessons: Lessons
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - number: the stage number, drawn in the badge.
    ///   - dimensionLabel: the small gold label above the title (from `content/stages.yaml`).
    ///   - doneCount: lessons done in this stage. Shown as "n of m done".
    ///   - lessonCount: lessons in this stage (from the content pack, never typed).
    ///   - about: the stage's description (from `content/stages.yaml`).
    ///   - isExpanded: whether the about text, bar and rows are showing.
    ///   - onExpandedChange: called with the state the header asks for.
    ///   - lessons: the stage's `LessonRow`s.
    public init(
        number: Int,
        badge: StageBadge,
        dimensionLabel: String,
        title: String,
        doneCount: Int,
        lessonCount: Int,
        about: String,
        isExpanded: Bool,
        onExpandedChange: @escaping (Bool) -> Void,
        @ViewBuilder lessons: () -> Lessons
    ) {
        self.number = number
        self.badge = badge
        self.dimensionLabel = dimensionLabel
        self.title = title
        self.doneCount = doneCount
        self.lessonCount = lessonCount
        self.about = about
        self.isExpanded = isExpanded
        self.onExpandedChange = onExpandedChange
        self.lessons = lessons()
    }

    /// What the header does when it is pressed: asks for the opposite of the state it was given.
    func requestToggle() { onExpandedChange(!isExpanded) }

    /// The bar's fill: the two counts as drawn.
    var progress: Double { lessonCount > 0 ? Double(doneCount) / Double(lessonCount) : 0 }

    /// Gold while the stage is under way, green once it is complete (the frame's own rule).
    var barStyle: ProgressBar.Style { badge == .complete ? .green : .gold }

    var spokenLabel: String {
        [StageAccordionText.spokenStage(number, locale: locale), title, dimensionLabel].joined(separator: ", ")
    }

    func spokenValue(isExpanded: Bool) -> String {
        [
            StageAccordionText.doneText(done: doneCount, of: lessonCount, locale: locale),
            StageAccordionText.spokenBadge(badge, locale: locale),
            StageAccordionText.spokenExpansion(isExpanded: isExpanded, locale: locale),
        ].joined(separator: ", ")
    }

    public var body: some View {
        DisclosureGroup(
            isExpanded: Binding(get: { isExpanded }, set: { onExpandedChange($0) })
        ) {
            StageAccordionDetail(about: about, progress: progress, barStyle: barStyle) { lessons }
        } label: {
            StageAccordionHeaderContent(
                number: number, badge: badge, dimensionLabel: dimensionLabel, title: title, doneCount: doneCount,
                lessonCount: lessonCount, isExpanded: isExpanded
            )
        }
        .disclosureGroupStyle(
            StageDisclosureStyle(
                spokenLabel: spokenLabel, spokenValue: { spokenValue(isExpanded: $0) }, onToggle: requestToggle
            )
        )
        .stageCard()
    }
}

extension View {
    /// The stage's white card: 1 pt default border, 20 pt continuous corners.
    func stageCard() -> some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.xl, style: .continuous)
        return frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(UsoolColor.Surface.card))
            .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
    }
}

/// The header as a button, and the rest below it when open.
private struct StageDisclosureStyle: DisclosureGroupStyle {
    let spokenLabel: String
    let spokenValue: (Bool) -> String
    let onToggle: () -> Void

    func makeBody(configuration: Configuration) -> some View {
        StageDisclosureBody(
            header: configuration.label, detail: configuration.content, isExpanded: configuration.isExpanded,
            spokenLabel: spokenLabel, spokenValue: spokenValue(configuration.isExpanded), onToggle: onToggle
        )
    }
}

private struct StageDisclosureBody<Header: View, Detail: View>: View {
    let header: Header
    let detail: Detail
    let isExpanded: Bool
    let spokenLabel: String
    let spokenValue: String
    let onToggle: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggle) { header }
                .buttonStyle(PressableSurfaceStyle(cornerRadius: StageAccordion<EmptyView>.cornerRadius))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenLabel)
                .accessibilityValue(spokenValue)
                .accessibilityAddTraits(.isButton)
            if isExpanded { detail }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.base), value: isExpanded)
    }
}

/// The about text, the stage bar and the rows: what opens and closes.
private struct StageAccordionDetail<Lessons: View>: View {
    let about: String
    let progress: Double
    let barStyle: ProgressBar.Style
    @ViewBuilder let lessons: Lessons

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            UsoolText(verbatim: about, style: .caption, color: UsoolColor.Text.secondary, lineHeight: .declared)
                .padding(.horizontal, UsoolSpace.scale[8])
                .padding(.bottom, UsoolSpace.scale[6])
            // The header already says "n of m done", so the bar is not a second stop for VoiceOver.
            ProgressBar(value: progress, style: barStyle, thickness: .compact)
                .accessibilityHidden(true)
                .padding(.horizontal, UsoolSpace.scale[8])
                .padding(.bottom, UsoolSpace.scale[5])
            VStack(alignment: .leading, spacing: 0) { lessons }
                .padding(.horizontal, UsoolSpace.scale[4])
                .padding(.bottom, UsoolSpace.scale[5])
        }
    }
}

/// Badge, dimension label, title, done count and the chevron. One layout for every stage: side by side until the
/// accessibility sizes, then stacked (03 §8).
private struct StageAccordionHeaderContent: View {
    let number: Int
    let badge: StageBadge
    let dimensionLabel: String
    let title: String
    let doneCount: Int
    let lessonCount: Int
    let isExpanded: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private var texts: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            UsoolText(verbatim: dimensionLabel, style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: title, style: .bodyL, weight: .extrabold)
            UsoolText(
                verbatim: StageAccordionText.doneText(done: doneCount, of: lessonCount, locale: locale),
                style: .micro, weight: .regular, color: UsoolColor.Text.muted
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var chevron: some View {
        Image(systemName: "chevron.down")
            .font(UsoolFont.font(.bodyXS, weight: .bold))
            .foregroundStyle(UsoolColor.Text.muted)
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.base), value: isExpanded)
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                    HStack {
                        StageBadgeDisc(number: number, badge: badge)
                        Spacer(minLength: UsoolSpace.scale[5])
                        chevron
                    }
                    texts
                }
            } else {
                HStack(spacing: UsoolSpace.scale[7]) {
                    StageBadgeDisc(number: number, badge: badge)
                    texts
                    chevron
                }
            }
        }
        .padding(.top, UsoolSpace.scale[7])
        .padding(.horizontal, UsoolSpace.scale[8])
        .padding(.bottom, UsoolSpace.scale[5])
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct StageBadgeDisc: View {
    static var baseSize: CGFloat { 40 }

    let number: Int
    let badge: StageBadge
    @ScaledMetric(relativeTo: UsoolFont.Style.bodyL.relativeTo) private var size = Self.baseSize

    var body: some View {
        UsoolText(
            verbatim: String(number), style: .bodyL, weight: .extrabold, color: badge.numberColor, alignment: .center
        )
            .frame(width: size, height: size)
            .background(Circle().fill(badge.fill))
    }
}

/// The header alone in a fixed state (previews and snapshots), inside the stage card.
struct StageAccordionHeaderFace: View {
    let number: Int
    let badge: StageBadge
    let dimensionLabel: String
    let title: String
    let doneCount: Int
    let lessonCount: Int
    let isExpanded: Bool
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(cornerRadius: StageAccordion<EmptyView>.cornerRadius, isPressed: isPressed) {
            StageAccordionHeaderContent(
                number: number, badge: badge, dimensionLabel: dimensionLabel, title: title, doneCount: doneCount,
                lessonCount: lessonCount, isExpanded: isExpanded
            )
        }
        .stageCard()
    }
}

#if DEBUG
private struct StageAccordionPreviewRows: View {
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

/// The rows' states the "Partial" previews use; their done count is counted from these, never typed.
private enum StageAccordionPreviewStates {
    static let partial: [LessonRow.State] = [.done, .done, .current, .notStarted]
}

private struct StageAccordionPreview: View {
    let stage: PathSampleStage
    let badge: StageBadge
    let states: [LessonRow.State]
    @State var isExpanded = true

    private var done: Int { states.filter { $0 == .done }.count }

    var body: some View {
        StageAccordion(
            number: stage.number, badge: badge, dimensionLabel: stage.dimensionLabel, title: stage.title,
            doneCount: done, lessonCount: stage.lessonCount, about: stage.about, isExpanded: isExpanded,
            onExpandedChange: { isExpanded = $0 },
            lessons: { StageAccordionPreviewRows(stage: stage, states: states) }
        )
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Surface.canvas)
    }
}

#Preview("Complete") {
    StageAccordionPreview(
        stage: PathSample.stage1, badge: .complete, states: [.done, .done, .done, .done]
    )
}

#Preview("Partial") {
    StageAccordionPreview(
        stage: PathSample.stage3, badge: .partial, states: StageAccordionPreviewStates.partial
    )
}

#Preview("Not started") {
    StageAccordionPreview(
        stage: PathSample.stage3, badge: .none,
        states: [.notStarted, .notStarted, .notStarted, .notStarted]
    )
}

#Preview("Collapsed") {
    StageAccordionPreview(
        stage: PathSample.stage3, badge: .partial, states: StageAccordionPreviewStates.partial,
        isExpanded: false
    )
}

#Preview("Pressed header") {
    StageAccordionHeaderFace(
        number: 3, badge: .partial, dimensionLabel: PathSample.stage3.dimensionLabel,
        title: PathSample.stage3.title, doneCount: StageAccordionPreviewStates.partial.filter { $0 == .done }.count,
        lessonCount: PathSample.stage3.lessonCount, isExpanded: true, isPressed: true
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView {
        StageAccordionPreview(
            stage: PathSample.stage3, badge: .partial, states: StageAccordionPreviewStates.partial
        )
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("AX5, collapsed") {
    ScrollView {
        StageAccordionPreview(
            stage: PathSample.stage3, badge: .partial, states: StageAccordionPreviewStates.partial,
            isExpanded: false
        )
    }
    .dynamicTypeSize(.accessibility5)
}
#endif
