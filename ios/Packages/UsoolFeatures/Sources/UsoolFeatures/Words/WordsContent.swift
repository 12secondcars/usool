import Foundation
import UsoolContent
import UsoolUI

/// The Words page's own words, from the catalog's `words.*` keys (docs/09 §7.20, verbatim from the frame). The words
/// themselves and the Names card's Arabic and title are the pack's.
struct WordsContent {
    let title: String
    let intro: String
    let namesCaption: String
    private let copy: AppCopy

    init(copy: AppCopy) {
        self.copy = copy
        title = copy("words.title")
        intro = copy("words.intro")
        namesCaption = copy("words.namesCaption")
    }

    /// "58 words from the book, in three sets", with the pack's count.
    func kicker(count: Int) -> String { copy("words.kicker", ["count": "\(count)"]) }

    /// The set's name (`words.set.*`), as the frame heads each set.
    func setName(_ dimension: UsoolContent.Dimension) -> String { copy("words.set.\(dimension.rawValue)") }

    /// "Iman", "Islam", "Ihsan", shown beside the set's count.
    func dimension(_ dimension: UsoolContent.Dimension) -> String { copy("words.dimension.\(dimension.rawValue)") }
}

/// The 99 Names page's own words, from the catalog's `names.*` keys (docs/09 §7.21). The Names and the title are the
/// pack's.
struct NamesContent {
    let back: String
    let intro: String
    let source: String
    let jump: String
    private let copy: AppCopy

    init(copy: AppCopy) {
        self.copy = copy
        back = copy("names.back")
        intro = copy("names.intro")
        source = copy("names.source")
        jump = copy("names.jump")
    }

    /// "Stage 2 · Belief": the lesson's stage number and the stage's kicker from the pack.
    func kicker(stage: Stage) -> String { "\(copy("names.stage", ["n": "\(stage.num)"])) · \(stage.kicker)" }

    /// One row of "Go to a Name" per Name: "1. Ar-Rahmaan".
    func jumpItems(_ names: [DivineName]) -> [JumpMenu.Item] {
        names.map {
            JumpMenu.Item(id: $0.number, label: copy("names.jumpItem", ["number": "\($0.number)", "name": $0.translit]))
        }
    }
}
