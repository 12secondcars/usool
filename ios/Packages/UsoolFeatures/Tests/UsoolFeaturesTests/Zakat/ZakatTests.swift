import Foundation
import Testing
import UsoolAPI
import UsoolData
import UsoolDomain
import UsoolUI
@testable import UsoolFeatures

// G3-13, the zakah lesson's live parts (PRD 6.12, prototype/Zakat.dc.html): today's nisab from `/nisab` behind the
// 12-hour cache, the currency (chosen, else the region's, else CAD), and the calculator's three results.

@MainActor
@Suite("Zakah lesson")
struct ZakatTests {
    /// QA §4.3's snapshot: gold 14,223.36 and silver 1,192.01 CAD, updated 29 Nov 2026.
    nonisolated private static let updated = Date(timeIntervalSince1970: 1_795_953_600)
    nonisolated private static let cad = NisabQuote(
        currency: "CAD",
        gold: NisabMetal(grams: 85, total: Decimal(string: "14223.36")!, perGram: Decimal(string: "167.33")!),
        silver: NisabMetal(grams: 595, total: Decimal(string: "1192.01")!, perGram: Decimal(string: "2.00")!),
        updated: updated
    )

    /// Answers from a script: one entry per call, in order.
    private actor Script: NisabLoading {
        private var answers: [Result<NisabReading, NisabLoadError>]
        private(set) var asked: [String] = []

        init(_ answers: [Result<NisabReading, NisabLoadError>]) { self.answers = answers }

        func nisab(currency: String) async throws -> NisabReading {
            asked.append(currency)
            return try answers.removeFirst().get()
        }
    }

    private static func fresh(_ quote: NisabQuote = cad) -> Result<NisabReading, NisabLoadError> {
        .success(NisabReading(quote: quote, isStale: false))
    }

    private func content() throws -> ZakatContent {
        ZakatContent(copy: try CatalogFixture.copy(), locale: Locale(identifier: "en_CA"), timeZone: .gmt)
    }

    // MARK: - The calculator's results (PRD 6.12 AC)

    @Test("8,000, 20,000 and 1,000 CAD give the three results the PRD names")
    func theThreeResults() async throws {
        let model = ZakatModel(loader: Script([Self.fresh()]), chosenCurrency: "CAD", regionCurrency: nil)
        await model.load()
        let content = try content()
        let between = try #require(model.result(for: 8000).map(content.result))
        #expect(between.state == .betweenSilverAndGold)
        #expect(between.headline == "Above silver, below gold")
        #expect(between.due == 200)
        #expect(between.note.hasSuffix("Scholars differ here."))
        let above = try #require(model.result(for: 20000).map(content.result))
        #expect(above.state == .aboveBoth)
        #expect(above.headline == "Above both nisab levels")
        #expect(above.due == 500)
        let below = try #require(model.result(for: 1000).map(content.result))
        #expect(below.state == .belowNisab)
        #expect(below.headline == "Below the nisab")
        #expect(below.due == 0)
        #expect(below.note.hasPrefix("No zakah is owed."))
    }

    @Test("The due amount is rounded to cents, half up, as the frame shows it")
    func dueIsRoundedToCents() async throws {
        let model = ZakatModel(loader: Script([Self.fresh()]), chosenCurrency: "CAD", regionCurrency: nil)
        await model.load()
        let result = try #require(model.result(for: Decimal(string: "1500.20")!).map(try content().result))
        #expect(result.due == Decimal(string: "37.51"))
    }

    @Test("The calculator starts at 8,000, and its hint names the currency")
    func calculatorTexts() throws {
        #expect(ZakatModel.startingAmount == "8000")
        let texts = try content().calculatorTexts(currency: "CAD")
        #expect(texts.title == "Try it with a number")
        #expect(texts.hint == "Cash, bank balances, stocks and funds you held all year (CAD)")
    }

    // MARK: - Currency

    @Test("The chosen currency wins, then the region's, then CAD")
    func currencyOrder() {
        let loader = Script([])
        #expect(ZakatModel(loader: loader, chosenCurrency: "GBP", regionCurrency: "USD").preferredCurrency == "GBP")
        #expect(ZakatModel(loader: loader, chosenCurrency: nil, regionCurrency: "USD").preferredCurrency == "USD")
        #expect(ZakatModel(loader: loader, chosenCurrency: nil, regionCurrency: nil).preferredCurrency == "CAD")
    }

    @Test("A currency the server does not price falls back to CAD")
    func unsupportedCurrencyFallsBackToCAD() async {
        let script = Script([.failure(.unsupportedCurrency), Self.fresh()])
        let model = ZakatModel(loader: script, chosenCurrency: nil, regionCurrency: "XAF")
        await model.load()
        #expect(await script.asked == ["XAF", "CAD"])
        #expect(model.currencyCode == "CAD")
        #expect(model.reading?.quote == Self.cad)
    }

    @Test("CAD that the server refuses is not asked for twice")
    func cadIsNotRetried() async {
        let script = Script([.failure(.unsupportedCurrency)])
        let model = ZakatModel(loader: script, chosenCurrency: "CAD", regionCurrency: nil)
        await model.load()
        #expect(await script.asked == ["CAD"])
        #expect(model.state == .unavailable)
    }

    // MARK: - Loading, stale and unavailable

    @Test("Before the first answer the nisab is loading, and with no answer and nothing cached it is unavailable")
    func loadingThenUnavailable() async {
        let model = ZakatModel(loader: Script([.failure(.unavailable)]), chosenCurrency: "CAD", regionCurrency: nil)
        #expect(model.state == .loading)
        await model.load()
        #expect(model.state == .unavailable)
        #expect(model.result(for: 8000) == nil)
    }

    @Test("A cached value served after a failed refresh is marked stale and still calculates")
    func staleStillCalculates() async throws {
        let stale = NisabReading(quote: Self.cad, isStale: true)
        let model = ZakatModel(loader: Script([.success(stale)]), chosenCurrency: "CAD", regionCurrency: nil)
        await model.load()
        #expect(model.reading?.isStale == true)
        #expect(model.result(for: 8000)?.band == .aboveSilverBelowGold)
        #expect(try content().failed(updated: Self.updated).hasPrefix("Couldn't update the nisab. Showing the last"))
    }

    @Test("Trying again after a failure keeps the value already shown, marked stale")
    func retryKeepsTheValue() async {
        let model = ZakatModel(
            loader: Script([Self.fresh(), .failure(.unavailable)]), chosenCurrency: "CAD", regionCurrency: nil
        )
        await model.load()
        await model.load()
        #expect(model.reading == NisabReading(quote: Self.cad, isStale: true))
    }

    @Test("A feed whose silver is above its gold is not a nisab, so nothing is calculated from it")
    func badFeedIsUnavailable() async {
        let bad = NisabQuote(
            currency: "CAD", gold: NisabMetal(grams: 85, total: 10, perGram: 1),
            silver: NisabMetal(grams: 595, total: 20, perGram: 1), updated: Self.updated
        )
        let model = ZakatModel(loader: Script([Self.fresh(bad)]), chosenCurrency: "CAD", regionCurrency: nil)
        await model.load()
        #expect(model.state == .unavailable)
    }

    // MARK: - The loader and its cache

    @Test("The server's answer becomes a quote with 85 g of gold and 595 g of silver, exactly as sent")
    func quoteFromTheServer() {
        let response = Components.Schemas.NisabResponse(
            currency: "CAD", gold: .init(perGram: 167.33, total: 14223.36),
            silver: .init(perGram: 2.0, total: 1192.01), updatedAt: Self.updated
        )
        #expect(NisabQuote(response) == NisabQuote(
            currency: "CAD",
            gold: NisabMetal(grams: 85, total: Decimal(string: "14223.36")!, perGram: Decimal(string: "167.33")!),
            silver: NisabMetal(grams: 595, total: Decimal(string: "1192.01")!, perGram: 2),
            updated: Self.updated
        ))
    }

    private final class Calls: @unchecked Sendable {
        var count = 0
        var fails = false
        var refuses = false
    }

    private func loader(_ calls: Calls, clock: LocalClock) throws -> APINisabLoader {
        let cache = RemoteCacheRepository(container: try UsoolModelContainer.inMemory(), clock: clock)
        return APINisabLoader(cache: cache) { currency in
            calls.count += 1
            if calls.refuses { throw UsoolAPIError.invalidRequest }
            if calls.fails { throw UsoolAPIError.network(code: -1009) }
            #expect(currency == "CAD")
            return Self.cad
        }
    }

    @Test("Within 12 hours the cached nisab is used; after that a failed refresh serves it as stale")
    func cacheThenStale() async throws {
        let clockTime = ClockTime(Self.updated)
        let clock = LocalClock(now: { clockTime.now }, calendar: .current, timeZone: .gmt)
        let calls = Calls()
        let loader = try loader(calls, clock: clock)
        #expect(try await loader.nisab(currency: "CAD") == NisabReading(quote: Self.cad, isStale: false))
        clockTime.now = Self.updated.addingTimeInterval(11 * 3600)
        #expect(try await loader.nisab(currency: "CAD").isStale == false)
        #expect(calls.count == 1)
        clockTime.now = Self.updated.addingTimeInterval(13 * 3600)
        calls.fails = true
        #expect(try await loader.nisab(currency: "CAD") == NisabReading(quote: Self.cad, isStale: true))
        #expect(calls.count == 2)
    }

    @Test("A refused currency is reported as unsupported; no answer and nothing cached, as unavailable")
    func loaderErrors() async throws {
        let clock = LocalClock(now: { Self.updated }, calendar: .current, timeZone: .gmt)
        let refused = Calls()
        refused.refuses = true
        await #expect(throws: NisabLoadError.unsupportedCurrency) {
            try await loader(refused, clock: clock).nisab(currency: "CAD")
        }
        let offline = Calls()
        offline.fails = true
        await #expect(throws: NisabLoadError.unavailable) {
            try await loader(offline, clock: clock).nisab(currency: "CAD")
        }
    }

    @Test("The scripted nisab for UI tests prices CAD only, with the price per gram worked out")
    func scriptedNisab() async throws {
        let script = ScriptedNisab(gold: Decimal(string: "14223.36")!, silver: Decimal(string: "1192.01")!,
                                   updated: Self.updated)
        #expect(try await script.nisab(currency: "CAD") == NisabReading(quote: Self.cad, isStale: false))
        await #expect(throws: NisabLoadError.unsupportedCurrency) { try await script.nisab(currency: "USD") }
    }

    private final class ClockTime: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }
}
