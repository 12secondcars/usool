import SwiftUI
import UsoolDesign

/// One lesson on the Path: a tick, a ring or an empty circle, the title and an optional Essential tag. The whole row
/// is one button. Values in, a closure out: the caller owns the title (from the content pack), the Essential label
/// (from the String Catalog) and the state, and decides where the tap goes. The row works nothing out: which lesson
/// is done or current is the progress logic's job.
///
/// VoiceOver hears the title and, when there is one, the tag, then the state and the position in words ("Current
/// lesson, Lesson 3 of 13"), so the tick and the ring are never the only signal. The words come from the UsoolUI
/// String Catalog under key-style names with their own default values.
///
/// One layout for the whole list: the icon, title and tag share a line until the text size is large, then they stack
/// for every row alike (03 §8). The choice is made from the text size alone, never from a row's content.
public struct LessonRow: View {
    public enum State: CaseIterable, Sendable {
        /// A completed lesson: a green disc with a white tick.
        case done
        /// The lesson in progress: a gold ring with a gold dot.
        case current
        /// Not started: an empty grey ring.
        case notStarted
    }

    /// 60 pt: the frame sets `min-height: 48px` on a content-box row with 6 pt padding above and below, so its rows
    /// are 60 pt tall (measured in Chrome).
    static var minimumHeight: CGFloat { 60 }
    static var cornerRadius: CGFloat { UsoolRadius.m }
    static var traits: AccessibilityTraits { .isButton }

    /// The text size from which the row stacks. From here a word of a real title no longer fits beside the icon and
    /// the tag on a 375 pt phone (measured by `LessonRowTests`).
    static var stacksFrom: DynamicTypeSize { .xxxLarge }

    static func usesStackedLayout(_ size: DynamicTypeSize) -> Bool { size >= stacksFrom }

    private let title: String
    private let position: Int
    private let count: Int
    private let state: State
    private let essentialLabel: String?
    private let action: () -> Void
    @Environment(\.isEnabled) private var environmentEnabled
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - title: the lesson title, as the content pack gives it.
    ///   - position: the lesson's place in its stage, from 1 (spoken, not drawn).
    ///   - count: how many lessons the stage has (spoken, not drawn).
    ///   - essentialLabel: the tag text, or `nil` (or empty) for a lesson that is not Essential.
    public init(
        title: String,
        position: Int,
        of count: Int,
        state: State,
        essentialLabel: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.position = position
        self.count = count
        self.state = state
        self.essentialLabel = essentialLabel
        self.action = action
    }

    /// What the button calls. The row is live only when its environment (an ancestor's `.disabled(true)`) allows it.
    func trigger(environmentEnabled: Bool) {
        guard environmentEnabled else { return }
        action()
    }

    /// The tag to show: an empty label is no tag (nothing is drawn or spoken for it).
    static func visibleTag(_ label: String?) -> String? {
        guard let label, !label.isEmpty else { return nil }
        return label
    }

    static func spokenState(_ state: State, locale: Locale, bundle: Bundle = .module) -> String {
        switch state {
        case .done:
            String(localized: "LessonRow.state.done", defaultValue: "Completed", bundle: bundle, locale: locale)
        case .current:
            String(localized: "LessonRow.state.current", defaultValue: "Current lesson", bundle: bundle, locale: locale)
        case .notStarted:
            String(localized: "LessonRow.state.notStarted", defaultValue: "Not started", bundle: bundle, locale: locale)
        }
    }

    static func spokenPosition(_ position: Int, of count: Int, locale: Locale, bundle: Bundle = .module) -> String {
        String(
            localized: "LessonRow.position", defaultValue: "Lesson \(position) of \(count)", bundle: bundle,
            locale: locale
        )
    }

    var spokenLabel: String { [title, Self.visibleTag(essentialLabel)].compactMap { $0 }.joined(separator: ", ") }

    func spokenValue(locale: Locale) -> String {
        [Self.spokenState(state, locale: locale), Self.spokenPosition(position, of: count, locale: locale)]
            .joined(separator: ", ")
    }

    public var body: some View {
        Button {
            trigger(environmentEnabled: environmentEnabled)
        } label: {
            LessonRowContent(title: title, state: state, essentialLabel: essentialLabel)
        }
        .buttonStyle(PressableSurfaceStyle(cornerRadius: Self.cornerRadius))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityValue(spokenValue(locale: locale))
        .accessibilityAddTraits(Self.traits)
    }
}

private struct LessonRowContent: View {
    let title: String
    let state: LessonRow.State
    let essentialLabel: String?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isEnabled) private var isEnabled

    private var titleText: some View {
        UsoolText(
            verbatim: title, style: .bodyS, weight: .semibold,
            color: isEnabled ? UsoolColor.Text.primary : UsoolColor.Text.muted, lineHeight: .declared
        )
    }

    @ViewBuilder private var tag: some View {
        if let label = LessonRow.visibleTag(essentialLabel) {
            Tag(verbatim: label, variant: .essential)
        }
    }

    var body: some View {
        Group {
            if LessonRow.usesStackedLayout(typeSize) {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                    HStack(spacing: UsoolSpace.scale[6]) {
                        LessonRowIcon(state: state)
                        tag
                    }
                    titleText
                }
            } else {
                HStack(spacing: UsoolSpace.scale[6]) {
                    LessonRowIcon(state: state)
                    titleText.frame(maxWidth: .infinity, alignment: .leading)
                    tag
                }
            }
        }
        .padding(.horizontal, UsoolSpace.scale[4])
        .padding(.vertical, UsoolSpace.scale[3])
        .frame(maxWidth: .infinity, minHeight: LessonRow.minimumHeight, alignment: .leading)
    }
}

/// The 26 pt state icon. It scales with the title, so a tick stays in proportion to the words beside it.
private struct LessonRowIcon: View {
    static var baseSize: CGFloat { 26 }
    static var dotSize: CGFloat { 10 }
    static var currentRing: CGFloat { 2 }
    static var notStartedRing: CGFloat { 1.5 }
    /// The frame's tick is a 13 pt box (`<svg width="13">`) stroked `FrameTick.strokeUnits` of its 24 unit grid wide.
    static var tickBox: CGFloat { 13 }

    let state: LessonRow.State
    @ScaledMetric(relativeTo: UsoolFont.Style.bodyS.relativeTo) private var size = Self.baseSize
    @ScaledMetric(relativeTo: UsoolFont.Style.bodyS.relativeTo) private var dot = Self.dotSize
    @ScaledMetric(relativeTo: UsoolFont.Style.bodyS.relativeTo) private var tick = Self.tickBox

    var body: some View {
        ZStack {
            switch state {
            case .done:
                Circle().fill(UsoolColor.Green.s700)
                FrameTick()
                    .stroke(
                        UsoolColor.Brand.white,
                        style: StrokeStyle(
                            lineWidth: tick * FrameTick.strokeUnits / FrameTick.grid, lineCap: .round, lineJoin: .round
                        )
                    )
                    .frame(width: tick, height: tick)
            case .current:
                Circle().strokeBorder(UsoolColor.Brand.gold, lineWidth: Self.currentRing)
                Circle().fill(UsoolColor.Brand.gold).frame(width: dot, height: dot)
            case .notStarted:
                Circle().strokeBorder(UsoolColor.Border.radioOff, lineWidth: Self.notStartedRing)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A row in a fixed state (previews and snapshots). A disabled face is a face under `.disabled(true)`.
struct LessonRowFace: View {
    let title: String
    let state: LessonRow.State
    var essentialLabel: String?
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(cornerRadius: LessonRow.cornerRadius, isPressed: isPressed) {
            LessonRowContent(title: title, state: state, essentialLabel: essentialLabel)
        }
    }
}

#if DEBUG
private extension LessonRow {
    static func sample(_ index: Int, state: State, tag: Bool = false) -> LessonRow {
        let stage = PathSample.stage3
        return LessonRow(
            title: stage.lessons[index].title, position: index + 1, of: stage.lessonCount, state: state,
            essentialLabel: tag ? PathSample.essentialLabel : nil, action: {}
        )
    }
}

#Preview("Done, current, not started") {
    VStack(spacing: 0) {
        LessonRow.sample(1, state: .done, tag: true)
        LessonRow.sample(2, state: .current, tag: true)
        LessonRow.sample(0, state: .notStarted)
        LessonRow.sample(3, state: .notStarted, tag: true)
    }
    .padding(UsoolSpace.scale[8])
    .background(UsoolColor.Surface.card)
}

#Preview("Pressed") {
    VStack(spacing: 0) {
        LessonRowFace(
            title: PathSample.stage3.lessons[1].title, state: .done, essentialLabel: PathSample.essentialLabel,
            isPressed: true
        )
        LessonRowFace(title: PathSample.stage3.lessons[2].title, state: .current, isPressed: true)
    }
    .padding(UsoolSpace.scale[8])
    .background(UsoolColor.Surface.card)
}

#Preview("Disabled") {
    VStack(spacing: 0) {
        LessonRow.sample(1, state: .done, tag: true)
        LessonRow.sample(3, state: .notStarted)
    }
    .disabled(true)
    .padding(UsoolSpace.scale[8])
    .background(UsoolColor.Surface.card)
}

#Preview("Longest title, AX3") {
    ScrollView {
        LessonRow(
            title: PathSample.longestLesson.title, position: PathSample.longestLesson.position,
            of: PathSample.longestLesson.stageLessonCount, state: .notStarted,
            essentialLabel: PathSample.essentialLabel, action: {}
        )
        .padding(UsoolSpace.scale[8])
    }
    .background(UsoolColor.Surface.card)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Longest title, AX5") {
    ScrollView {
        LessonRow(
            title: PathSample.longestLesson.title, position: PathSample.longestLesson.position,
            of: PathSample.longestLesson.stageLessonCount, state: .current,
            essentialLabel: PathSample.essentialLabel, action: {}
        )
        .padding(UsoolSpace.scale[8])
    }
    .background(UsoolColor.Surface.card)
    .dynamicTypeSize(.accessibility5)
}
#endif
