import UsoolContent
import UsoolUI

/// Everything about a lesson's place in the path that the renderer shows but the lesson does not hold: its stage,
/// its position in the stage, its words, and where "next" goes. Read once from the content store, then plain
/// values; the renderer never reaches back into the store.
public struct LessonContext: Equatable {
    public let stageNumber: Int
    public let stageTitle: String
    /// 1-based position in the stage.
    public let lessonNumber: Int
    public let lessonCount: Int
    public let words: [WordLinks.Word]
    public let destination: NextLessonDestination
    public let previousTitle: String?
    /// The four imams, in the pack's order, for the `imams` block (empty when the lesson has none to show).
    public let imams: [Imam]
    /// Ids of the chips that open a word; the others show but do nothing.
    let linkableWordIds: Set<String>

    public init(store: ContentStore, lesson: Lesson) {
        let stage = store.stage(forLesson: lesson)
        let ids = stage?.lessonIds ?? []
        let index = ids.firstIndex(of: lesson.id)
        stageNumber = stage?.num ?? 0
        stageTitle = stage?.title ?? ""
        lessonNumber = (index ?? 0) + 1
        lessonCount = max(ids.count, 1)
        words = (lesson.wordChips ?? []).map(Self.word)
        linkableWordIds = Set((lesson.wordChips ?? []).compactMap(\.wordId))
        imams = lesson.blocks.contains { $0.type == .imams } ? store.pack.imams : []
        previousTitle = index.flatMap { $0 > 0 ? store.lesson(id: ids[$0 - 1])?.title : nil }
        if lesson.checkInId != nil {
            destination = .checkIn
        } else if let next = lesson.next?.lessonId.flatMap({ store.lesson(id: $0) }) {
            destination = .next(title: next.title)
        } else {
            destination = .endOfPath
        }
    }

    /// A chip's label is "translit · meaning", exactly as the pack has it; the component joins the halves back
    /// the same way. A label with no separator is one word and is shown whole. A chip without a Words entry keeps
    /// its label as its id and is not tappable.
    private static func word(_ chip: WordChip) -> WordLinks.Word {
        let id = chip.wordId ?? chip.label
        let parts = chip.label.components(separatedBy: " · ")
        guard parts.count > 1 else { return WordLinks.Word(id: id, label: chip.label) }
        return WordLinks.Word(id: id, transliteration: parts[0], meaning: parts.dropFirst().joined(separator: " · "))
    }
}
