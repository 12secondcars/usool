import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NisabCard")
struct NisabCardTests {
    private static let updated = Date(timeIntervalSince1970: 1_795_996_800) // 29 Nov 2026, 7 pm in Toronto
    private static let locale = Locale(identifier: "en_CA")

    // Neutral figures: previews and tests never carry a real nisab value.
    private var card: NisabCard {
        NisabCard(
            currencyCode: "CAD", updated: Self.updated,
            gold: .init(grams: 85, total: 1000, perGram: 10),
            silver: .init(grams: 595, total: 500, perGram: 1)
        )
    }

    @Test func defaultAndAX3() {
        assertSnapshot(of: card.padding(20), name: "nisab_card")
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(of: card.padding(20), name: "nisab_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("G1-44 amounts use FormatStyle.Currency in the given code")
    func totalsAreWholeAndPerGramHasCents() {
        #expect(NisabCard.total(1234.5, code: "CAD", locale: Self.locale) == "$1,235")
        #expect(NisabCard.perGram(1.5, code: "CAD", locale: Self.locale) == "$1.50")
        #expect(NisabCard.total(1234.5, code: "USD", locale: Self.locale).contains("1,235"))
    }

    @Test("G1-44 the updated day is the day in the environment's time zone, not the machine's")
    func updatedDayFollowsTheTimeZone() throws {
        let toronto = try #require(TimeZone(identifier: "America/Toronto"))
        #expect(NisabCard.day(Self.updated, locale: Self.locale, timeZone: toronto).contains("29"))
        #expect(NisabCard.day(Self.updated, locale: Self.locale, timeZone: .gmt).contains("30"))
    }

    @Test("G1-44 the grams come from the values, not from the view")
    func gramsComeFromTheValues() {
        #expect(card.gold.grams == 85)
        #expect(card.silver.grams == 595)
    }

    @Test("A11Y-3 each metal reads as one sentence with its grams, total and price per gram")
    func metalAccessibilityLabel() {
        let label = card.label(for: card.gold, name: "Gold", locale: Self.locale)
        #expect(label.contains("Gold"))
        #expect(label.contains("85"))
        #expect(label.contains("$1,000"))
        #expect(label.contains("$10.00"))
    }

    @Test("G1-43 the tiles stack from one step above the default, so the per-gram line is never split")
    func tilesStackAboveTheDefault() {
        #expect(!NisabCard.isStacked(for: .large))
        #expect(NisabCard.isStacked(for: .xLarge))
        #expect(NisabCard.isStacked(for: .xxxLarge))
        #expect(NisabCard.isStacked(for: .accessibility5))
    }
}
