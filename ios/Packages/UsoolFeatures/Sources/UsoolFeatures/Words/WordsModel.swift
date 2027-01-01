import Foundation
import Observation
import UsoolContent

/// The Words tab (G3-15, PRD 6.14, frame 09): the three sets in the frame's order (Iman, Islam, Ihsan), each with its
/// words in the pack's order, the Names card's Arabic and title, and the word a lesson's link landed on.
@MainActor
@Observable
final class WordsModel {
    struct WordSet: Identifiable {
        let dimension: UsoolContent.Dimension
        let words: [Word]
        var id: UsoolContent.Dimension { dimension }
    }

    static let order: [UsoolContent.Dimension] = [.iman, .islam, .ihsan]

    let sets: [WordSet]
    /// The content's `allah` entry, in Arabic script.
    let namesArabic: String
    /// The title of the lesson that links to the 99 Names (lesson 2.4).
    let namesTitle: String
    /// The word a link landed on, tinted until `clearHighlight`.
    private(set) var highlighted: String?

    private let ids: Set<String>

    init?(store: ContentStore) {
        guard let allah = store.word(id: "allah"), let lesson = NamesModel.lesson(in: store) else { return nil }
        sets = Self.order.map { dimension in
            WordSet(dimension: dimension, words: store.words.filter { $0.set == dimension })
        }
        namesArabic = allah.arabic
        namesTitle = lesson.title
        ids = Set(store.words.map(\.id))
    }

    /// Highlights the word and returns its id to scroll to; nil, and nothing highlighted, for an unknown word.
    @discardableResult
    func land(on wordId: String) -> String? {
        guard ids.contains(wordId) else { return nil }
        highlighted = wordId
        return wordId
    }

    func clearHighlight() { highlighted = nil }
}

/// The 99 Names (G3-15, PRD 6.14, frames 09b and 09c) as one list in number order, under the lesson that teaches them.
struct NamesModel {
    let names: [DivineName]
    let title: String
    let stage: Stage

    init?(store: ContentStore) {
        guard let lesson = Self.lesson(in: store), let stage = store.stage(forLesson: lesson) else { return nil }
        names = store.names.sorted { $0.number < $1.number }
        title = lesson.title
        self.stage = stage
    }

    /// The lesson with a link to the Names (lesson 2.4), found in the pack rather than by its id.
    static func lesson(in store: ContentStore) -> Lesson? {
        store.lessons.first { lesson in
            lesson.blocks.contains { if case let .link(link) = $0 { link.destination == "names" } else { false } }
        }
    }
}
