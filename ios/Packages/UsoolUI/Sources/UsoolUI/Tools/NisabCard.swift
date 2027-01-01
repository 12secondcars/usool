import SwiftUI
import UsoolDesign

/// The black card with today's nisab in the user's currency: the value of 85 g of gold and 595 g of silver and the
/// price per gram. Everything is a plain value from the caller (the feature layer reads the API or its cache); this
/// view does no arithmetic and knows no nisab figure. Money is formatted with `FormatStyle.Currency`, whole
/// units for the totals and cents for the price per gram.
public struct NisabCard: View {
    public struct Metal: Hashable, Sendable {
        public let grams: Int
        public let total: Decimal
        public let perGram: Decimal

        public init(grams: Int, total: Decimal, perGram: Decimal) {
            self.grams = grams
            self.total = total
            self.perGram = perGram
        }
    }

    private let currencyCode: String
    private let updated: Date
    let gold: Metal
    let silver: Metal
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(currencyCode: String, updated: Date, gold: Metal, silver: Metal) {
        self.currencyCode = currencyCode
        self.updated = updated
        self.gold = gold
        self.silver = silver
    }

    /// From one step above the default the two tiles stack, so each gets the full width and the per-gram line
    /// never has to split ("$10.00" / "per gram") inside a half-width tile.
    static func isStacked(for size: DynamicTypeSize) -> Bool { size >= .xLarge }

    static func total(_ value: Decimal, code: String, locale: Locale) -> String {
        let style = Decimal.FormatStyle.Currency.currency(code: code)
            .rounded(rule: .toNearestOrAwayFromZero)
            .precision(.fractionLength(0))
            .locale(locale)
        return value.formatted(style)
    }

    static func perGram(_ value: Decimal, code: String, locale: Locale) -> String {
        value.formatted(.currency(code: code).locale(locale))
    }

    /// The tile's last line: the price of a gram, then "per gram".
    static func perGramLine(_ value: Decimal, code: String, locale: Locale) -> String {
        String(localized: "\(perGram(value, code: code, locale: locale)) per gram", bundle: .module)
    }

    /// Inside a tile, around its three lines.
    static let tilePadding = UsoolSpace.scale[6]
    /// Between the two tiles, side by side or stacked.
    static let tileGap = UsoolSpace.scale[5]

    /// The day the figures were updated, in the time zone of the environment (the user's, unless a parent sets one).
    static func day(_ date: Date, locale: Locale, timeZone: TimeZone) -> String {
        var style = Date.FormatStyle(date: .abbreviated).locale(locale)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// One sentence for VoiceOver: the metal, its weight, the total and the price per gram.
    func label(for metal: Metal, name: String, locale: Locale) -> String {
        let total = Self.total(metal.total, code: currencyCode, locale: locale)
        let price = Self.perGram(metal.perGram, code: currencyCode, locale: locale)
        return String(localized: "\(name), \(metal.grams) grams: \(total), \(price) per gram", bundle: .module)
    }

    private func tile(
        title: String, name: String, color: Color, metal: Metal
    ) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: title, style: .micro, color: color)
            UsoolText(
                verbatim: Self.total(metal.total, code: currencyCode, locale: locale), style: .titleM,
                color: UsoolColor.Text.onDark
            )
            UsoolText(
                verbatim: Self.perGramLine(metal.perGram, code: currencyCode, locale: locale),
                style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Self.tilePadding)
        .background(
            RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Text.onDark.opacity(0.12))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label(for: metal, name: name, locale: locale)))
    }

    private var goldName: String { String(localized: "Gold", bundle: .module) }
    private var silverName: String { String(localized: "Silver", bundle: .module) }

    public var body: some View {
        let stacked = Self.isStacked(for: dynamicTypeSize)
        Card(.feature) {
            let header = stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[1]))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: UsoolSpace.scale[4]))
            header {
                UsoolText(
                    verbatim: String(localized: "Nisab today · \(currencyCode)", bundle: .module),
                    style: .kicker, color: UsoolColor.Text.onDarkMuted
                )
                if !stacked { Spacer(minLength: 0) }
                UsoolText(
                    verbatim: String(
                        localized: "Updated \(Self.day(updated, locale: locale, timeZone: timeZone))", bundle: .module
                    ),
                    style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted
                )
            }
            let tiles = stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Self.tileGap))
                : AnyLayout(HStackLayout(alignment: .top, spacing: Self.tileGap))
            tiles {
                tile(
                    title: String(localized: "Gold · \(gold.grams) g", bundle: .module), name: goldName,
                    color: UsoolColor.Brand.gold, metal: gold
                )
                tile(
                    title: String(localized: "Silver · \(silver.grams) g", bundle: .module), name: silverName,
                    color: UsoolColor.Text.onDarkMuted, metal: silver
                )
            }
        }
    }
}

#if DEBUG
private let previewUpdated = Date(timeIntervalSince1970: 1_795_996_800)

// Neutral figures: previews never carry a real nisab value.
#Preview("CAD") {
    NisabCard(
        currencyCode: "CAD", updated: previewUpdated,
        gold: .init(grams: 85, total: 1000, perGram: 10), silver: .init(grams: 595, total: 500, perGram: 1)
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("USD, en_US") {
    NisabCard(
        currencyCode: "USD", updated: previewUpdated,
        gold: .init(grams: 85, total: 1000, perGram: 10), silver: .init(grams: 595, total: 500, perGram: 1)
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .environment(\.locale, Locale(identifier: "en_US"))
}

#Preview("AX5") {
    ScrollView {
        NisabCard(
            currencyCode: "CAD", updated: previewUpdated,
            gold: .init(grams: 85, total: 1000, perGram: 10), silver: .init(grams: 595, total: 500, perGram: 1)
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
