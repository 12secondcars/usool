import OSLog
import SwiftUI
import UsoolContent
import UsoolUI

/// "Lesson open" signposts (G1-45): the time to map a lesson's blocks, visible in Instruments. A file-level value,
/// because a generic type cannot hold a stored static.
private let lessonSignposter = OSSignposter(subsystem: "app.usool", category: "lesson")

/// Draws one lesson from the content pack: the header, the blocks, then the key points, words, reflection prompt and
/// the way on. Every layout decision comes from the lesson's data (its blocks and `template`); no lesson, stage or
/// title is named anywhere in this code. It does not scroll and does not navigate: the lesson screen (G3-07) wraps
/// it in a scroll view and acts on `actions`.
///
/// `live` is the live-content slot (`LessonLiveContent`): the screen that owns today's prayer times and nisab
/// passes a closure that draws them. With no closure the slot draws nothing.
public struct LessonRenderer<Live: View>: View {
    private let lesson: Lesson
    private let context: LessonContext
    private let settings: LessonRenderSettings
    private let actions: LessonRenderActions
    private let reflectNote: Binding<String>?
    private let isNoteLocked: Bool
    private let live: (LessonLiveContent) -> Live
    private let presentations: [BlockPresentation]

    public init(
        lesson: Lesson,
        context: LessonContext,
        settings: LessonRenderSettings,
        actions: LessonRenderActions = LessonRenderActions(),
        reflectNote: Binding<String>? = nil,
        isNoteLocked: Bool = false,
        @ViewBuilder live: @escaping (LessonLiveContent) -> Live
    ) {
        let signpost = lessonSignposter.beginInterval("lesson.map", id: lessonSignposter.makeSignpostID())
        self.lesson = lesson
        self.context = context
        self.settings = settings
        self.actions = actions
        self.reflectNote = reflectNote
        self.isNoteLocked = isNoteLocked
        self.live = live
        presentations = lesson.blocks.map(BlockPresentation.init)
        lessonSignposter.endInterval("lesson.map", signpost)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[11]) {
            if !lesson.template.hasCompactBar {
                LessonHeader(
                    stageNumber: context.stageNumber, stageTitle: context.stageTitle,
                    lessonNumber: context.lessonNumber, lessonCount: context.lessonCount,
                    title: lesson.title, readMinutes: lesson.minutes, isEssential: lesson.essential
                )
            }
            // The lesson's opening paragraph, under "n min read" as the frames draw it (`Schools.dc.html`).
            if let intro = lesson.intro { RichText(intro) }
            template
            closing
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[8])
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Templates

    /// The one place a template is chosen. Exhaustive, so a new template cannot be added without deciding how it
    /// draws.
    @ViewBuilder private var template: some View {
        switch lesson.template {
        case .article:
            ArticleTemplate(blocks: blockList)
        case .guide:
            WuduGuideView(blocks: blockList, stepThrough: actions.stepThrough)
        case .prayerSteps:
            HowToPrayView(blocks: blockList, stepThrough: actions.stepThrough, prayNow: actions.prayNow)
        case .prayerReference:
            PrayerReferenceView(blocks: blockList)
        case .schools:
            SchoolsTemplate(blocks: blockList)
        case .prayerTimes:
            PrayerTimesTemplate(blocks: blockList)
        case .zakat:
            ZakahView(blocks: blockList)
        }
    }

    private var blockList: BlockList<Live> {
        BlockList(
            presentations: presentations, settings: settings, imams: context.imams,
            openLink: actions.openLink, live: live
        )
        .reporting(ids: lesson.blocks.map(\.id), to: actions.blockReached)
    }

    // MARK: End of lesson

    @ViewBuilder private var closing: some View {
        if let keyPoints = lesson.keyPoints, !keyPoints.isEmpty {
            KeyPoints(keyPoints)
        }
        if !context.words.isEmpty {
            WordLinks(words: context.words) { id in
                if context.linkableWordIds.contains(id) { actions.openWord(id) }
            }
        }
        if let prompt = lesson.reflect {
            ReflectCard(
                prompt: prompt, note: isNoteLocked ? nil : reflectNote, isLocked: isNoteLocked,
                onUnlock: actions.unlockNote
            )
        }
        NextLessonButton(
            context.destination, previousTitle: context.previousTitle,
            onContinue: actions.continueTapped, onPrevious: actions.previousTapped
        )
    }
}

extension LessonRenderer where Live == EmptyView {
    /// A lesson with no live-content slot: the blocks and templates that need live data draw nothing.
    public init(
        lesson: Lesson,
        context: LessonContext,
        settings: LessonRenderSettings,
        actions: LessonRenderActions = LessonRenderActions(),
        reflectNote: Binding<String>? = nil,
        isNoteLocked: Bool = false
    ) {
        self.init(
            lesson: lesson, context: context, settings: settings, actions: actions, reflectNote: reflectNote,
            isNoteLocked: isNoteLocked, live: { _ in EmptyView() }
        )
    }
}

/// A lesson's blocks, in order, ready to draw, with everything a block may need that is not in the block itself.
struct BlockList<Live: View> {
    let presentations: [BlockPresentation]
    let settings: LessonRenderSettings
    let treatment: BlockTreatment
    let imams: [Imam]
    let openLink: (LessonLink) -> Void
    let live: (LessonLiveContent) -> Live
    /// The block ids, in the same order as `presentations`, and who hears when one scrolls into view (the lesson
    /// screen saves the furthest one). Nil when nobody listens.
    private(set) var ids: [String] = []
    private(set) var reached: ((String) -> Void)?

    init(
        presentations: [BlockPresentation],
        settings: LessonRenderSettings,
        treatment: BlockTreatment = .standard,
        imams: [Imam] = [],
        openLink: @escaping (LessonLink) -> Void = { _ in },
        live: @escaping (LessonLiveContent) -> Live
    ) {
        self.presentations = presentations
        self.settings = settings
        self.treatment = treatment
        self.imams = imams
        self.openLink = openLink
        self.live = live
    }

    /// The same list drawn with another treatment (the prayer template's).
    func treated(_ treatment: BlockTreatment) -> Self {
        Self(
            presentations: presentations, settings: settings, treatment: treatment, imams: imams,
            openLink: openLink, live: live
        )
        .reporting(ids: ids, to: reached)
    }

    /// The block's id when a listener should hear about it scrolling into view. Never for a live slot with no live
    /// content (a modifier would turn its empty view into one that takes a gap in the list), nor for the imams, which
    /// draw as several cards that a modifier would reach one by one. The blocks after them still mark the place.
    func reportedId(at index: Int) -> String? {
        guard reached != nil, ids.indices.contains(index) else { return nil }
        switch presentations[index] {
        case .live: return Live.self == EmptyView.self ? nil : ids[index]
        case .imams: return nil
        default: return ids[index]
        }
    }

    /// The same list, telling `reached` the id of each block that scrolls into view.
    func reporting(ids: [String], to reached: ((String) -> Void)?) -> Self {
        var list = self
        list.ids = ids
        list.reached = reached
        return list
    }
}

extension BlockList where Live == EmptyView {
    init(
        presentations: [BlockPresentation],
        settings: LessonRenderSettings,
        treatment: BlockTreatment = .standard,
        imams: [Imam] = [],
        openLink: @escaping (LessonLink) -> Void = { _ in }
    ) {
        self.init(
            presentations: presentations, settings: settings, treatment: treatment, imams: imams,
            openLink: openLink, live: { _ in EmptyView() }
        )
    }
}

/// The shared block list: each block through `LessonBlockView`, evenly spaced.
struct SharedBlockList<Live: View>: View {
    let blocks: BlockList<Live>

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            ForEach(blocks.presentations.indices, id: \.self) { index in
                let block = LessonBlockView(
                    blocks.presentations[index], settings: blocks.settings, treatment: blocks.treatment,
                    imams: blocks.imams, openLink: blocks.openLink, live: blocks.live
                )
                if let id = blocks.reportedId(at: index), let reached = blocks.reached {
                    block.onScrollVisibilityChange(threshold: 0.5) { visible in
                        if visible { reached(id) }
                    }
                } else {
                    block
                }
            }
        }
    }
}

/// `article`: running text with the blocks around it.
struct ArticleTemplate<Live: View>: View {
    let blocks: BlockList<Live>

    var body: some View { SharedBlockList(blocks: blocks) }
}

/// `guide`, the Wudu guide of PRD §6.7 (ghusl's lesson uses it too): a how-to. It uses the same block list as an
/// article: the steps, checklists and school comparisons are blocks like any other, so the template adds no layout
/// of its own.
struct WuduGuideView<Live: View>: View {
    let blocks: BlockList<Live>
    /// "Step through it" (G3-09), above the blocks so it is the first thing under the header. Nil draws nothing.
    var stepThrough: (title: String, action: () -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            if let stepThrough {
                UsoolButton("\(stepThrough.title)", variant: .secondary, width: .fill, action: stepThrough.action)
            }
            SharedBlockList(blocks: blocks)
        }
    }
}

/// `prayerSteps`, the prayer walkthrough of PRD §6.8. Steps that carry a posture and a label draw as
/// `PrayerStep` (figure, "Step n of 12 · Posture", phrases), and a four-column table draws as `PrayerStructureTable`.
struct HowToPrayView<Live: View>: View {
    let blocks: BlockList<Live>
    /// "Large steps" (G3-10), above the blocks. Nil draws nothing.
    var stepThrough: (title: String, action: () -> Void)?
    /// The "pray now" bridge, after the blocks. Nil draws nothing.
    var prayNow: LessonRenderActions.PrayNow?

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            if let stepThrough {
                UsoolButton("\(stepThrough.title)", variant: .secondary, width: .fill, action: stepThrough.action)
            }
            SharedBlockList(blocks: blocks.treated(.prayer))
            if let prayNow {
                Card(.tintGreen) {
                    RichText(prayNow.message, style: .bodyL, weight: .semibold, color: UsoolColor.Text.primary)
                    UsoolButton("\(prayNow.start)", width: .fill, action: prayNow.onStart)
                    UsoolButton("\(prayNow.later)", variant: .ghost, width: .fill, action: prayNow.onLater)
                }
                .accessibilityIdentifier("prayNow")
            }
        }
    }
}

/// `schools`: the four schools. The `imams` block draws one `ImamCard` per imam from the pack's list, and school
/// comparisons highlight the injected school. The blocks need nothing a plain list does not already give them.
/// `prayerReference`, the prayer reference of PRD §6.9 (frame 08b): the blocks in the prayer treatment, so the
/// structure table (prayers, units, first two aloud or silent, sittings) draws as `PrayerStructureTable`, which
/// stacks into rows from AX1. The content check makes sure a lesson with this template has that table.
struct PrayerReferenceView<Live: View>: View {
    let blocks: BlockList<Live>

    var body: some View { SharedBlockList(blocks: blocks.treated(.prayer)) }
}

struct SchoolsTemplate<Live: View>: View {
    let blocks: BlockList<Live>

    var body: some View { SharedBlockList(blocks: blocks) }
}

/// `prayerTimes`: today's times first (the injected live content), then the lesson's own blocks. Without a live
/// slot only the static blocks show.
struct PrayerTimesTemplate<Live: View>: View {
    let blocks: BlockList<Live>

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            blocks.live(.prayerTimes)
            SharedBlockList(blocks: blocks)
        }
    }
}

/// `zakat`, the Zakah lesson (PRD §6.12): the static blocks draw as they are; today's nisab and the calculator are
/// `live` blocks, filled in place by the injected live content.
struct ZakahView<Live: View>: View {
    let blocks: BlockList<Live>

    var body: some View { SharedBlockList(blocks: blocks) }
}

extension Template {
    /// The zakah template opens under frame `Zakat`'s compact bar (back, kicker and title; H-64 (d)), which the lesson
    /// screen draws, so the renderer draws no header of its own. Every other template has `LessonHeader`.
    var hasCompactBar: Bool { self == .zakat }
}
