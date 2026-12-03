import OSLog
import SwiftUI
import UsoolContent
import UsoolUI

/// Draws one lesson from the content pack: the header, the blocks, then the key points, words, reflection prompt and
/// the way on. Every layout decision comes from the lesson's data (its blocks and `template`); no lesson, stage or
/// title is named anywhere in this code. It does not scroll and does not navigate: the lesson screen (G3-07) wraps
/// it in a scroll view and acts on `actions`.
public struct LessonRenderer: View {
    private let lesson: Lesson
    private let context: LessonContext
    private let settings: LessonRenderSettings
    private let actions: LessonRenderActions
    private let reflectNote: Binding<String>?
    private let presentations: [BlockPresentation]

    public init(
        lesson: Lesson,
        context: LessonContext,
        settings: LessonRenderSettings,
        actions: LessonRenderActions = LessonRenderActions(),
        reflectNote: Binding<String>? = nil
    ) {
        let signpost = Self.signposter.beginInterval("lesson.map", id: Self.signposter.makeSignpostID())
        self.lesson = lesson
        self.context = context
        self.settings = settings
        self.actions = actions
        self.reflectNote = reflectNote
        presentations = lesson.blocks.map(BlockPresentation.init)
        Self.signposter.endInterval("lesson.map", signpost)
    }

    /// "Lesson open" signposts (G1-45): the time to map a lesson's blocks, visible in Instruments.
    static let signposter = OSSignposter(subsystem: "app.usool", category: "lesson")

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[11]) {
            LessonHeader(
                stageNumber: context.stageNumber, stageTitle: context.stageTitle,
                lessonNumber: context.lessonNumber, lessonCount: context.lessonCount,
                title: lesson.title, readMinutes: lesson.minutes, isEssential: lesson.essential
            )
            template
            closing
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[8])
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Templates

    /// The one place a template is chosen. Exhaustive, so a new template cannot be added without deciding how it
    /// draws. `article` and `guide` are built here. The other four are filled in by G1-48; until then they draw
    /// through the shared block list, which shows their static blocks and skips the ones that need a live component.
    @ViewBuilder private var template: some View {
        switch lesson.template {
        case .article:
            ArticleTemplate(blocks: blockList)
        case .guide:
            GuideTemplate(blocks: blockList)
        case .prayerSteps, .schools, .prayerTimes, .zakat:
            SharedBlockList(blocks: blockList)
        }
    }

    private var blockList: BlockList {
        BlockList(presentations: presentations, settings: settings, openLink: actions.openLink)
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
            ReflectCard(prompt: prompt, note: reflectNote)
        }
        NextLessonButton(
            context.destination, previousTitle: context.previousTitle,
            onContinue: actions.continueTapped, onPrevious: actions.previousTapped
        )
    }
}

/// A lesson's blocks, in order, ready to draw.
struct BlockList {
    let presentations: [BlockPresentation]
    let settings: LessonRenderSettings
    let openLink: (LessonLink) -> Void
}

/// The shared block list: each block through `LessonBlockView`, evenly spaced.
struct SharedBlockList: View {
    let blocks: BlockList

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            ForEach(blocks.presentations.indices, id: \.self) { index in
                LessonBlockView(blocks.presentations[index], settings: blocks.settings, openLink: blocks.openLink)
            }
        }
    }
}

/// `article`: running text with the blocks around it.
struct ArticleTemplate: View {
    let blocks: BlockList

    var body: some View { SharedBlockList(blocks: blocks) }
}

/// `guide`: a how-to (wudu, ghusl). It uses the same block list as an article: the steps, checklists and school
/// comparisons are blocks like any other, so the template adds no layout of its own.
struct GuideTemplate: View {
    let blocks: BlockList

    var body: some View { SharedBlockList(blocks: blocks) }
}
