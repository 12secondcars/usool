import Foundation
import Testing
@testable import UsoolDomain

/// Exact decimals from strings; a Double literal would not be exact (14223.36 is not representable).
private func dec(_ text: String) -> Decimal { Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))! }

/// QA §4.3 Zakat inputs: gold 14,223.36 and silver 1,192.01 CAD (the prototype's 29 Nov 2026 snapshot).
private let nisab = Zakat.Nisab(gold: dec("14223.36"), silver: dec("1192.01"))!
private let canada = Locale(identifier: "en_CA")

private func cad(_ value: Decimal) -> String {
    value.formatted(.currency(code: "CAD").locale(canada))
}

struct ZakatCase: Sendable, CustomTestStringConvertible {
    let id: String
    let amount: String
    let band: Zakat.Band
    let head: String
    let due: String
    var testDescription: String { "\(id) \(amount)" }
}

@Suite("Zakat")
struct ZakatTests {
    @Test("ZK-1 to ZK-3: band and amount due", arguments: [
        ZakatCase(id: "ZK-1", amount: "8000", band: .aboveSilverBelowGold,
                  head: "Above silver, below gold", due: "$200.00"),
        ZakatCase(id: "ZK-2", amount: "20000", band: .aboveBoth, head: "Above both nisab levels", due: "$500.00"),
        ZakatCase(id: "ZK-3", amount: "1000", band: .belowNisab, head: "Below the nisab", due: "$0.00"),
    ])
    func bands(_ row: ZakatCase) {
        let result = Zakat.result(amount: dec(row.amount), nisab: nisab)
        #expect(result.band == row.band)
        #expect(result.band.catalogKey == row.head)
        #expect(cad(result.due) == row.due)
    }

    @Test("ZK-4: an amount exactly at a nisab counts as above it (≥)")
    func atThresholds() {
        let atSilver = Zakat.result(amount: dec("1192.01"), nisab: nisab)
        #expect(atSilver.band == .aboveSilverBelowGold)
        #expect(atSilver.due == dec("29.80025"))

        let atGold = Zakat.result(amount: dec("14223.36"), nisab: nisab)
        #expect(atGold.band == .aboveBoth)
        #expect(atGold.due == dec("355.584"))

        #expect(Zakat.result(amount: dec("1192.00"), nisab: nisab).band == .belowNisab)
        #expect(Zakat.result(amount: dec("1192.00"), nisab: nisab).due == 0)
        #expect(Zakat.result(amount: dec("14223.35"), nisab: nisab).band == .aboveSilverBelowGold)
    }

    @Test("ZK-5: empty or invalid input is 0 and below the nisab", arguments: ["", "abc", "-5", "   ", ".", "1e5"])
    func invalidInput(_ text: String) {
        #expect(Zakat.parseAmount(text, locale: canada) == 0)
        let result = Zakat.result(text: text, locale: canada, nisab: nisab)
        #expect(result.amount == 0)
        #expect(result.band == .belowNisab)
        #expect(result.band.catalogKey == "Below the nisab")
        #expect(cad(result.due) == "$0.00")
    }

    @Test("ZK-5: \"1,000.50\" uses the locale's separators")
    func groupedInput() {
        #expect(Zakat.parseAmount("1,000.50", locale: canada) == dec("1000.50"))
        #expect(Zakat.result(text: "1,000.50", locale: canada, nisab: nisab).band == .belowNisab)
    }

    struct ParseCase: Sendable, CustomTestStringConvertible {
        let text: String
        let locale: String
        let expected: String
        var testDescription: String { "\(locale) \(text.debugDescription)" }
    }

    @Test("Locale-aware parsing: digits, one decimal separator, grouping only between digits", arguments: [
        ParseCase(text: "8000", locale: "en_CA", expected: "8000"),
        ParseCase(text: " 8000 ", locale: "en_CA", expected: "8000"),
        ParseCase(text: "8,000", locale: "en_CA", expected: "8000"),
        ParseCase(text: "1,192.01", locale: "en_CA", expected: "1192.01"),
        ParseCase(text: ".5", locale: "en_CA", expected: "0.5"),
        ParseCase(text: "5.", locale: "en_CA", expected: "5"),
        ParseCase(text: "0", locale: "en_CA", expected: "0"),
        ParseCase(text: "1.000,50", locale: "de_DE", expected: "1000.50"),
        ParseCase(text: "1000,5", locale: "de_DE", expected: "1000.5"),
        ParseCase(text: "1\u{00A0}000,50", locale: "fr_CA", expected: "1000.50"),
        ParseCase(text: "1\u{202F}000,50", locale: "fr_CA", expected: "1000.50"),
        ParseCase(text: "1 000,50", locale: "fr_CA", expected: "1000.50"),
        ParseCase(text: "1,00,000", locale: "en_IN", expected: "100000"),
        ParseCase(text: "٨٠٠٠", locale: "ar_SA", expected: "8000"),
        ParseCase(text: "1.000,50", locale: "en_CA", expected: "0"),
        ParseCase(text: "1,000.50", locale: "de_DE", expected: "0"),
        ParseCase(text: "1.2.3", locale: "en_CA", expected: "0"),
        ParseCase(text: "1,,000", locale: "en_CA", expected: "0"),
        ParseCase(text: ",100", locale: "en_CA", expected: "0"),
        ParseCase(text: "100,", locale: "en_CA", expected: "0"),
        ParseCase(text: "+5", locale: "en_CA", expected: "0"),
        ParseCase(text: "$8000", locale: "en_CA", expected: "0"),
        ParseCase(text: "12abc", locale: "en_CA", expected: "0"),
        ParseCase(text: "½", locale: "en_CA", expected: "0"),
        ParseCase(text: "Ⅻ", locale: "en_CA", expected: "0"),
    ])
    func parsing(_ row: ParseCase) {
        #expect(Zakat.parseAmount(row.text, locale: Locale(identifier: row.locale)) == dec(row.expected))
    }

    @Test("A very long number never crashes and is never negative")
    func longNumber() {
        let value = Zakat.parseAmount(String(repeating: "9", count: 60), locale: canada)
        #expect(value >= 0)
        #expect(Zakat.result(amount: value, nisab: nisab).band == .aboveBoth)
    }

    @Test("Zero, negative and NaN amounts are treated as 0", arguments: ["0", "-0.01", "-20000"])
    func zeroAndNegative(_ amount: String) {
        let result = Zakat.result(amount: dec(amount), nisab: nisab)
        #expect(result.amount == 0)
        #expect(result.band == .belowNisab)
        #expect(result.due == 0)
    }

    @Test("NaN amount is treated as 0")
    func notANumber() {
        let result = Zakat.result(amount: .nan, nisab: nisab)
        #expect(result.amount == 0)
        #expect(result.band == .belowNisab)
        #expect(result.due == 0)
    }

    @Test("The rate is exactly 2.5% (PRD §6.12)")
    func rate() {
        #expect(Zakat.rate == dec("0.025"))
        let lowNisab = Zakat.Nisab(gold: 2000, silver: 1000)!
        #expect(Zakat.result(amount: dec("1000.50"), nisab: lowNisab).due == dec("25.0125"))
    }

    @Test("A nisab needs two positive values with silver no higher than gold")
    func nisabValidation() {
        #expect(Zakat.Nisab(gold: dec("14223.36"), silver: dec("1192.01")) != nil)
        #expect(Zakat.Nisab(gold: 100, silver: 100) != nil)
        #expect(Zakat.Nisab(gold: 100, silver: 101) == nil)
        #expect(Zakat.Nisab(gold: 0, silver: 0) == nil)
        #expect(Zakat.Nisab(gold: 100, silver: 0) == nil)
        #expect(Zakat.Nisab(gold: -1, silver: -2) == nil)
        #expect(Zakat.Nisab(gold: .nan, silver: 1) == nil)
        #expect(Zakat.Nisab(gold: 100, silver: .nan) == nil)
        #expect(nisab.gold == dec("14223.36"))
        #expect(nisab.silver == dec("1192.01"))
    }

    @Test("Bands are ordered by amount over a sweep of whole dollars")
    func monotonic() {
        var previous = Zakat.Band.belowNisab
        for dollars in stride(from: 0, through: 20000, by: 7) {
            let band = Zakat.result(amount: Decimal(dollars), nisab: nisab).band
            #expect(band.rank >= previous.rank)
            previous = band
        }
        #expect(previous == .aboveBoth)
    }
}
