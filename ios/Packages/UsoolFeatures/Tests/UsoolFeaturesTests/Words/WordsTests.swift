import Foundation
import Testing
import UsoolContent
@testable import UsoolFeatures

// G3-15, Words and the 99 Names (PRD 6.14, frames 09, 09b and 09c): every word in its set and every Name in order,
// both from the pack; a lesson's word link opens Words on that word. Counts come from the pack, never literals.

@MainActor
@Suite("Words and the 99 Names")
struct WordsTests {
    private func words() throws -> WordsModel { try #require(WordsModel(store: try PackFixture.store())) }
    private func names() throws -> NamesModel { try #require(NamesModel(store: try PackFixture.store())) }

    @Test("The three sets in the frame's order, each with its words in the pack's order")
    func setsInOrder() throws {
        let model = try words()
        let pack = try PackFixture.store().words
        #expect(model.sets.map(\.dimension) == [.iman, .islam, .ihsan])
        for set in model.sets {
            #expect(set.words.map(\.id) == pack.filter { $0.set == set.dimension }.map(\.id))
        }
        #expect(model.sets.flatMap(\.words).count == pack.count)
    }

    @Test("The Names card shows the pack's Allah and the Names lesson's title")
    func namesEntry() throws {
        let model = try words()
        let store = try PackFixture.store()
        #expect(model.namesArabic == store.word(id: "allah")?.arabic)
        #expect(model.namesTitle == "The 99 Names of God")
    }

    @Test("A word link lands on its word and highlights it until the highlight is cleared")
    func landsOnAWord() throws {
        let model = try words()
        #expect(model.land(on: "wudu") == "wudu")
        #expect(model.highlighted == "wudu")
        model.clearHighlight()
        #expect(model.highlighted == nil)
        #expect(model.land(on: "no-such-word") == nil)
        #expect(model.highlighted == nil)
    }

    @Test("Every Name, in number order, with a jump row for each")
    func namesInOrder() throws {
        let model = try names()
        let pack = try PackFixture.store().names
        #expect(model.names.map(\.number) == pack.map(\.number).sorted())
        #expect(model.names.map(\.number) == Array(1...pack.count))
        let content = NamesContent(copy: try CatalogFixture.copy())
        #expect(content.jumpItems(model.names).first?.label == "1. Ar-Rahmaan")
        #expect(content.jumpItems(model.names).count == pack.count)
    }

    @Test("The Names page's kicker is its lesson's stage, and its title the lesson's")
    func namesHeader() throws {
        let model = try names()
        let content = NamesContent(copy: try CatalogFixture.copy())
        #expect(content.kicker(stage: model.stage) == "Stage 2 · Belief")
        #expect(model.title == "The 99 Names of God")
        #expect(content.back == "Back to Words")
    }

    @Test("The words on the Words page, with the pack's count")
    func wordsPage() throws {
        let content = WordsContent(copy: try CatalogFixture.copy())
        let count = try PackFixture.store().words.count
        #expect(content.kicker(count: count) == "\(count) words from the book, in three sets")
        #expect(content.setName(.islam) == "Worship")
        #expect(content.dimension(.ihsan) == "Ihsan")
    }

    @Test("A word link selects Words at its top and asks it to land on the word")
    func navigatorOpensAWord() {
        let navigator = AppNavigator()
        navigator.select(.path)
        navigator.open(.lesson(id: "1.1"))
        navigator.setPath([.names], for: .words)
        navigator.open(.word(setId: "iman", wordId: "shahadah"))
        #expect(navigator.selectedTab == .words)
        #expect(navigator.path(for: .words).isEmpty)
        #expect(navigator.path(for: .path) == [.lesson(id: "1.1")])
        #expect(navigator.wordFocus == "shahadah")
        navigator.consumeWordFocus()
        #expect(navigator.wordFocus == nil)
    }
}
