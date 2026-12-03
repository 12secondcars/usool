import Foundation

/// The zakah calculator in lesson 3.9 (PRD §6.12, prototype `Zakat` frame). A learning aid, not a ruling.
///
/// Only the figures the specs state are used: the rate is 2.5% (PRD §6.12); the gold and silver nisab values come
/// from `/nisab` at run time (the tests use the QA §4.3 snapshot, gold 14,223.36 and silver 1,192.01 CAD).
/// The three bands and their order follow the prototype: at or above gold, else at or above silver, else below.
public enum Zakat {
    /// 2.5%, one-fortieth (PRD §6.12). Built from integers so it is exact.
    public static let rate = Decimal(sign: .plus, exponent: -3, significand: 25)

    /// The longest amount `parseAmount` reads, in characters (separators included) once surrounding whitespace is
    /// trimmed. Longer text is invalid input and counts as 0, like any other invalid input (QA ZK-5); the UI can use
    /// this as the field's cap. 100 is far above any real amount (1,000,000,000,000.00 is 20 characters) and inside
    /// what `Decimal(string:)` reads: it gives nil for more than 165 integer digits or a first digit past the 128th
    /// decimal place, which used to become a silent 0 (165 nines read "above both", 166 nines "below the nisab").
    /// Within the cap, digits past `Decimal`'s 38 significant ones are dropped, never rounded up, so a long amount
    /// just under a nisab stays under it.
    public static let maximumAmountLength = 100

    /// The nisab in the user's currency: the value of 85 g of gold and of 595 g of silver, from `/nisab`.
    public struct Nisab: Equatable, Sendable {
        public let gold: Decimal
        public let silver: Decimal

        /// Fails unless both values are positive numbers and silver is not above gold. The three bands assume the
        /// silver nisab is the lower one; a feed that says otherwise is treated as bad data, not reinterpreted.
        public init?(gold: Decimal, silver: Decimal) {
            guard !gold.isNaN, !silver.isNaN, silver > 0, gold >= silver else { return nil }
            self.gold = gold
            self.silver = silver
        }
    }

    /// Where an amount sits against the two nisab values. `catalogKey` is the String Catalog key: the English source
    /// string as the prototype and QA §4.3 write it.
    public enum Band: Equatable, Sendable, CaseIterable {
        case belowNisab
        case aboveSilverBelowGold
        case aboveBoth

        public var catalogKey: String {
            switch self {
            case .belowNisab: "Below the nisab"
            case .aboveSilverBelowGold: "Above silver, below gold"
            case .aboveBoth: "Above both nisab levels"
            }
        }

        /// Low to high, for ordering checks.
        var rank: Int {
            switch self {
            case .belowNisab: 0
            case .aboveSilverBelowGold: 1
            case .aboveBoth: 2
            }
        }
    }

    public struct Result: Equatable, Sendable {
        /// The amount used: never negative (invalid or negative input counts as 0).
        public let amount: Decimal
        public let band: Band
        /// `amount × 2.5%` when at or above the silver nisab, else 0. Exact, with no rounding: show `roundedDue`.
        public let due: Decimal

        /// `due` rounded to cents (two decimal places), half away from zero, as the prototype shows it: its
        /// `toLocaleString` with two fraction digits uses ECMA-402's default `halfExpand`, so 1,500.20 gives 37.505,
        /// shown as $37.51. Show this value. `FormatStyle.Currency` rounds half to even by default and would show
        /// the exact `due` as $37.50; for a currency with cents (CAD, USD) a value already at two places prints
        /// unchanged. A currency with other minor units would need its own rounding of `due`, not of this value.
        /// The prototype multiplies in binary floating point, so at a few half cents (1,192.60 gives 29.815) it shows
        /// the lower cent; this is exact `Decimal` maths and always rounds a true half cent up.
        public var roundedDue: Decimal {
            var exact = due
            var rounded = Decimal()
            NSDecimalRound(&rounded, &exact, 2, .plain)
            return rounded
        }
    }

    /// The calculator result. An amount exactly at a nisab counts as above it (QA ZK-4).
    public static func result(amount: Decimal, nisab: Nisab) -> Result {
        let amount = amount.isNaN || amount < 0 ? 0 : amount
        if amount >= nisab.gold {
            return Result(amount: amount, band: .aboveBoth, due: amount * rate)
        }
        if amount >= nisab.silver {
            return Result(amount: amount, band: .aboveSilverBelowGold, due: amount * rate)
        }
        return Result(amount: amount, band: .belowNisab, due: 0)
    }

    /// Parses then calculates; anything that is not a valid amount, including text longer than `maximumAmountLength`,
    /// counts as 0 (QA ZK-5).
    public static func result(text: String, locale: Locale, nisab: Nisab) -> Result {
        result(amount: parseAmount(text, locale: locale), nisab: nisab)
    }

    /// Reads what the user typed, using the locale's decimal and grouping separators. Accepts digits (any script),
    /// at most one decimal separator, and grouping separators only between digit groups of the usual sizes, in at
    /// most `maximumAmountLength` characters. Anything else, including a sign, a currency symbol, an empty field or
    /// longer text, gives 0 (QA ZK-5).
    /// Malformed grouping gives 0 rather than a guess, so "1000.50" typed in German is not read as 100,050.
    public static func parseAmount(_ text: String, locale: Locale) -> Decimal {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= maximumAmountLength else { return 0 }
        let decimalSeparator = locale.decimalSeparator ?? "."
        let grouping = groupingCharacters(for: locale)
        var groups = [""]
        var fraction = ""
        var seenDecimal = false
        for character in trimmed {
            if let digit = asciiDigit(character) {
                if seenDecimal {
                    fraction.append(digit)
                } else {
                    groups[groups.count - 1].append(digit)
                }
            } else if !seenDecimal, String(character) == decimalSeparator {
                seenDecimal = true
            } else if !seenDecimal, grouping.contains(character) {
                groups.append("")
            } else {
                return 0
            }
        }
        let integer = groups.joined()
        guard groupsAreWellFormed(groups), !(integer.isEmpty && fraction.isEmpty) else { return 0 }
        let plain = (integer.isEmpty ? "0" : integer) + (fraction.isEmpty ? "" : "." + fraction)
        // Within maximumAmountLength this always parses; the fallback is only a guard.
        return Decimal(string: plain, locale: Locale(identifier: "en_US_POSIX")) ?? 0
    }

    // MARK: Helpers

    /// The locale's grouping separator; any kind of space counts when the locale groups with a space (fr_CA uses
    /// U+00A0, fr_FR U+202F, and people type a plain space).
    private static func groupingCharacters(for locale: Locale) -> Set<Character> {
        let separator = Set(locale.groupingSeparator ?? ",")
        let spaces: Set<Character> = [" ", "\u{00A0}", "\u{202F}"]
        return separator.contains(where: \.isWhitespace) ? separator.union(spaces) : separator
    }

    /// One decimal digit in any script ("8", "٨", "８") as an ASCII digit; nil for anything else ("½", "Ⅻ").
    private static func asciiDigit(_ character: Character) -> Character? {
        guard character.unicodeScalars.count == 1,
              let scalar = character.unicodeScalars.first,
              scalar.properties.numericType == .decimal,
              let value = scalar.properties.numericValue,
              (0...9).contains(value)
        else { return nil }
        return Character(Unicode.Scalar(UInt8(48 + Int(value))))
    }

    /// No separator, or a first group of 1 to 3 digits, middle groups of 2 or 3 (Indian grouping), last group of 3.
    private static func groupsAreWellFormed(_ groups: [String]) -> Bool {
        guard groups.count > 1, let first = groups.first, let last = groups.last else { return true }
        let middle = groups.dropFirst().dropLast()
        return (1...3).contains(first.count) && last.count == 3 && middle.allSatisfy { (2...3).contains($0.count) }
    }
}
