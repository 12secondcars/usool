import SwiftUI
import UsoolDesign

/// One small block per prayer-unit: dark green where the Quran is recited aloud, light green where it is silent.
/// The caller says how many units there are and how many, from the first, are aloud; this view works out nothing
/// about the prayer. Blocks are a picture, so the view is one accessibility element whose label says the same in
/// words ("4 units, first two aloud"), built from the inputs through the String Catalog.
public struct UnitBlocks: View {
    /// `green.700`, the same dark green as the primary button.
    static var aloudColor: Color { UsoolColor.Green.s700 }
    /// The prototype's `#BFE3BF`, which has no token: the brand green at 25% on white gives exactly that colour.
    static var silentColor: Color { UsoolColor.Brand.green.opacity(0.25) }

    private let units: Int
    private let aloudCount: Int
    @ScaledMetric(relativeTo: .caption) private var blockWidth: CGFloat = 22
    @ScaledMetric(relativeTo: .caption) private var blockHeight: CGFloat = 10

    /// - Parameters:
    ///   - units: how many blocks to draw (negative counts as none).
    ///   - aloudCount: how many of the first blocks are aloud; clamped to `0...units`.
    public init(units: Int, aloudCount: Int) {
        self.units = max(0, units)
        self.aloudCount = min(max(0, aloudCount), max(0, units))
    }

    /// For each block, whether it is aloud.
    var isAloud: [Bool] { (0..<units).map { $0 < aloudCount } }

    // MARK: Words

    static func unitsText(units: Int, locale: Locale = .current) -> String {
        String(localized: "\(units) units", bundle: .module, locale: locale)
    }

    /// "first two aloud" or "all silent", as the prototype words it (two units both aloud read "first two aloud").
    static func voiceText(units: Int, aloudCount: Int, locale: Locale = .current) -> String {
        let aloud = min(max(0, aloudCount), max(0, units))
        if aloud == 0 { return String(localized: "all silent", bundle: .module, locale: locale) }
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        formatter.locale = locale
        let spoken = formatter.string(from: NSNumber(value: aloud)) ?? "\(aloud)"
        return String(localized: "first \(spoken) aloud", bundle: .module, locale: locale)
    }

    /// The text alternative: "4 units, first two aloud".
    static func summary(units: Int, aloudCount: Int, locale: Locale = .current) -> String {
        let count = unitsText(units: units, locale: locale)
        let voice = voiceText(units: units, aloudCount: aloudCount, locale: locale)
        return "\(count), \(voice)"
    }

    /// The visible line under a prayer's name: "4 units · first two aloud".
    static func line(units: Int, aloudCount: Int, locale: Locale = .current) -> String {
        let count = unitsText(units: units, locale: locale)
        let voice = voiceText(units: units, aloudCount: aloudCount, locale: locale)
        return "\(count) · \(voice)"
    }

    @Environment(\.locale) private var locale

    public var body: some View {
        HStack(spacing: UsoolSpace.scale[2]) {
            ForEach(Array(isAloud.enumerated()), id: \.offset) { _, aloud in
                RoundedRectangle(cornerRadius: UsoolRadius.xs, style: .continuous)
                    .fill(aloud ? Self.aloudColor : Self.silentColor)
                    .frame(width: blockWidth, height: blockHeight)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Self.summary(units: units, aloudCount: aloudCount, locale: locale)))
    }
}

/// The key to the blocks: dark is aloud, light is silent, and one block is one unit. Shown once per list.
public struct UnitBlocksLegend: View {
    static var texts: [String] {
        [
            String(localized: "Quran aloud", bundle: .module),
            String(localized: "Quran silent", bundle: .module),
            String(localized: "One block = one prayer-unit", bundle: .module),
        ]
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var swatchWidth: CGFloat = 14
    @ScaledMetric(relativeTo: .caption) private var swatchHeight: CGFloat = 10

    public init() {}

    private func swatch(_ color: Color, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: UsoolSpace.scale[3]) {
            RoundedRectangle(cornerRadius: UsoolRadius.xs, style: .continuous)
                .fill(color)
                .frame(width: swatchWidth, height: swatchHeight)
                .accessibilityHidden(true)
            UsoolText(verbatim: text, style: .micro, weight: .regular, color: UsoolColor.Text.secondary)
        }
    }

    public var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[3]))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: UsoolSpace.scale[7]))
        let texts = Self.texts
        layout {
            swatch(UnitBlocks.aloudColor, texts[0])
            swatch(UnitBlocks.silentColor, texts[1])
            UsoolText(verbatim: texts[2], style: .micro, weight: .regular, color: UsoolColor.Text.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
#Preview("Aloud, silent, mixed") {
    VStack(alignment: .leading, spacing: 12) {
        UnitBlocks(units: 2, aloudCount: 2)
        UnitBlocks(units: 4, aloudCount: 0)
        UnitBlocks(units: 3, aloudCount: 2)
        UnitBlocks(units: 4, aloudCount: 2)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Legend") {
    UnitBlocksLegend().padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    VStack(alignment: .leading, spacing: 12) {
        UnitBlocks(units: 4, aloudCount: 2)
        UnitBlocksLegend()
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
