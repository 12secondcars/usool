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

    struct RoundingCase: Sendable, CustomTestStringConvertible {
        let amount: String
        /// `amount × 2.5%`, exact.
        let due: String
        let rounded: String
        /// What the prototype shows for this amount.
        let shown: String
        var testDescription: String { "\(amount) → \(shown)" }
    }

    /// `shown` is the prototype's own output: the `money(n * RATE)` code in the `Zakat` frame's script, run in
    /// JavaScriptCore on 2 Dec 2026. `toLocaleString` with two fraction digits rounds half away from zero (ECMA-402's
    /// default `halfExpand`), where `FormatStyle.Currency` rounds half to even and shows 37.505 as $37.50.
    @Test("The due is rounded to cents half away from zero, as the prototype shows it", arguments: [
        // Exact half cents.
        RoundingCase(amount: "1500.20", due: "37.505", rounded: "37.51", shown: "$37.51"),
        RoundingCase(amount: "1192.20", due: "29.805", rounded: "29.81", shown: "$29.81"),
        RoundingCase(amount: "1193.80", due: "29.845", rounded: "29.85", shown: "$29.85"),
        RoundingCase(amount: "1500.60", due: "37.515", rounded: "37.52", shown: "$37.52"),
        RoundingCase(amount: "2000.20", due: "50.005", rounded: "50.01", shown: "$50.01"),
        RoundingCase(amount: "8000.20", due: "200.005", rounded: "200.01", shown: "$200.01"),
        RoundingCase(amount: "9999.80", due: "249.995", rounded: "250.00", shown: "$250.00"),
        RoundingCase(amount: "12345.40", due: "308.635", rounded: "308.64", shown: "$308.64"),
        RoundingCase(amount: "14223.80", due: "355.595", rounded: "355.60", shown: "$355.60"),
        RoundingCase(amount: "100000.20", due: "2500.005", rounded: "2500.01", shown: "$2,500.01"),
        // Either side of a half cent, the QA thresholds, and ZK-1 to ZK-3.
        RoundingCase(amount: "1500.19", due: "37.50475", rounded: "37.50", shown: "$37.50"),
        RoundingCase(amount: "1500.21", due: "37.50525", rounded: "37.51", shown: "$37.51"),
        RoundingCase(amount: "1192.01", due: "29.80025", rounded: "29.80", shown: "$29.80"),
        RoundingCase(amount: "14223.36", due: "355.584", rounded: "355.58", shown: "$355.58"),
        RoundingCase(amount: "8000", due: "200", rounded: "200", shown: "$200.00"),
        RoundingCase(amount: "20000", due: "500", rounded: "500", shown: "$500.00"),
        RoundingCase(amount: "1000", due: "0", rounded: "0", shown: "$0.00"),
    ])
    func roundedDue(_ row: RoundingCase) {
        let result = Zakat.result(amount: dec(row.amount), nisab: nisab)
        #expect(result.due == dec(row.due))
        #expect(result.roundedDue == dec(row.rounded))
        #expect(cad(result.roundedDue) == row.shown)
    }

    /// The prototype multiplies in binary floating point, so a few half cents land just below the tie there:
    /// 1,192.60 × 0.025 is 29.814999999999998 and shows as $29.81. The domain's maths is exact `Decimal` (G1-11), so it
    /// rounds the true 29.815 up. Of the 47,020 half-cent dues from the silver nisab to 20,000, 1,112 differ this way.
    @Test("Exact maths: a half cent the prototype's floating point puts below the tie still rounds up")
    func roundedDueIsExact() {
        let result = Zakat.result(amount: dec("1192.60"), nisab: nisab)
        #expect(result.due == dec("29.815"))
        #expect(result.roundedDue == dec("29.82"))
        #expect(cad(result.roundedDue) == "$29.82")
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

    @Test("ZK-5: text longer than the field cap is invalid input: 0 and below the nisab", arguments: [
        String(repeating: "9", count: Zakat.maximumAmountLength + 1),
        // Decimal(string:) reads 165 nines but gives nil for 166; both are over the cap and read the same way.
        String(repeating: "9", count: 165),
        String(repeating: "9", count: 166),
        // The cap counts every character typed, separators included: 78 digits, 103 characters.
        Array(repeating: "999", count: 26).joined(separator: ","),
        // Past the 128th decimal place Decimal(string:) gives nil too.
        "0." + String(repeating: "0", count: 128) + "1",
    ])
    func overLongInput(_ text: String) {
        #expect(text.count > Zakat.maximumAmountLength)
        #expect(Zakat.parseAmount(text, locale: canada) == 0)
        let result = Zakat.result(text: text, locale: canada, nisab: nisab)
        #expect(result.amount == 0)
        #expect(result.band == .belowNisab)
        #expect(result.band.catalogKey == "Below the nisab")
        #expect(cad(result.roundedDue) == "$0.00")
    }

    @Test("Up to the field cap every well-formed amount is read, and extra digits never lift it over a nisab")
    func atTheCap() {
        #expect(Zakat.maximumAmountLength == 100)
        let longest = String(repeating: "9", count: Zakat.maximumAmountLength)
        #expect(Zakat.result(text: longest, locale: canada, nisab: nisab).band == .aboveBoth)
        #expect(Zakat.result(text: " \(longest)\n", locale: canada, nisab: nisab).band == .aboveBoth)
        let smallest = "." + String(repeating: "0", count: Zakat.maximumAmountLength - 2) + "1"
        #expect(smallest.count == Zakat.maximumAmountLength)
        #expect(Zakat.parseAmount(smallest, locale: canada) > 0)
        // Decimal keeps 38 significant digits and drops the rest, so a long amount just under a nisab stays under it.
        let justBelowSilver = "1192.00" + String(repeating: "9", count: Zakat.maximumAmountLength - 7)
        #expect(Zakat.result(text: justBelowSilver, locale: canada, nisab: nisab).band == .belowNisab)
        let justBelowGold = "14223.35" + String(repeating: "9", count: Zakat.maximumAmountLength - 8)
        #expect(Zakat.result(text: justBelowGold, locale: canada, nisab: nisab).band == .aboveSilverBelowGold)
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
