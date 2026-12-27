import SwiftUI
import UsoolDesign

public enum CardVariant: CaseIterable, Sendable {
    /// White, 1 pt `border.default`, radius 20.
    case standard
    /// Black feature card (Next prayer, Nisab), radius 22.
    case feature
    case tintGold
    case tintGreen
    /// White with a 2 pt gold outline (the next prayer on the Prayer tab).
    case outlinedGold

    /// Elevation is a border, never a shadow (03 §4.4).
    static let hasShadow = false

    var cornerRadius: CGFloat { self == .feature ? UsoolRadius.xxl : UsoolRadius.xl }

    var fill: Color {
        switch self {
        case .standard, .outlinedGold: UsoolColor.Surface.card
        case .feature: UsoolColor.Brand.black
        case .tintGold: UsoolColor.Surface.goldTint
        case .tintGreen: UsoolColor.Surface.greenTint
        }
    }

    var borderColor: Color? {
        switch self {
        case .standard: UsoolColor.Border.default
        case .outlinedGold: UsoolColor.Brand.gold
        case .feature, .tintGold, .tintGreen: nil
        }
    }

    var borderWidth: CGFloat {
        switch self {
        case .standard: 1
        case .outlinedGold: 2
        case .feature, .tintGold, .tintGreen: 0
        }
    }

    /// 16 for list cards, 18 for feature cards (03 §4.1).
    var padding: CGFloat { self == .feature ? UsoolSpace.scale[9] : UsoolSpace.scale[8] }
}

/// How wide a card's left and right padding is. A card holding running text can give its words 8 pt back at
/// accessibility text sizes, where one word ("recommended.") can be wider than the text area of a 375 pt phone
/// (ADR 025 addendum, 16 Dec 2026; H-39 aj). Nothing changes at the other sizes.
public enum CardSides: Sendable {
    /// The variant's own padding at every text size: 16 for list cards, 18 for feature cards (03 §4.1).
    case standard
    /// 8 pt (`scale[4]`) at accessibility text sizes, the variant's own padding at the others.
    case narrowAtAccessibilitySizes

    /// The padding at the left and right edges.
    public func padding(for variant: CardVariant, isAccessibilitySize: Bool) -> CGFloat {
        switch self {
        case .standard: variant.padding
        case .narrowAtAccessibilitySizes: isAccessibilitySize ? UsoolSpace.scale[4] : variant.padding
        }
    }
}

/// Padding and row gap of a card. `compact` is for dense list cards (the prototype's Prayer tab card: 12 top and
/// bottom, 16 at the sides, 8 between rows); the default is unchanged.
enum CardMetrics {
    static func padding(_ variant: CardVariant, compact: Bool) -> EdgeInsets {
        if compact {
            return EdgeInsets(
                top: UsoolSpace.scale[6], leading: UsoolSpace.scale[8], bottom: UsoolSpace.scale[6],
                trailing: UsoolSpace.scale[8]
            )
        }
        let all = variant.padding
        return EdgeInsets(top: all, leading: all, bottom: all, trailing: all)
    }

    static func rowSpacing(compact: Bool) -> CGFloat { compact ? UsoolSpace.scale[4] : UsoolSpace.scale[6] }
}

/// A surface for one idea. Content comes in as a view builder; the card supplies the fill, border, radius
/// (continuous corners) and padding.
public struct Card<Content: View>: View {
    private let variant: CardVariant
    private let compact: Bool
    private let sides: CardSides
    private let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameter compact: tighter padding and row gap for dense list cards (the Prayer tab's).
    /// - Parameter sides: `.narrowAtAccessibilitySizes` for a card that holds running text, so its words keep their
    ///   width at accessibility sizes. The card reads the text size itself.
    public init(
        _ variant: CardVariant = .standard, compact: Bool = false, sides: CardSides = .standard,
        @ViewBuilder content: () -> Content
    ) {
        self.variant = variant
        self.compact = compact
        self.sides = sides
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: variant.cornerRadius, style: .continuous)
        let metrics = CardMetrics.padding(variant, compact: compact)
        // `CardSides` owns the narrow rule. A compact card's own 16 pt side padding is never widened by it (a feature
        // variant's 18 pt is not used there), hence the `min`.
        let horizontal = min(
            metrics.leading,
            sides.padding(for: variant, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
        )
        VStack(alignment: .leading, spacing: CardMetrics.rowSpacing(compact: compact)) { content }
            .padding(.vertical, metrics.top)
            .padding(.horizontal, horizontal)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(variant.fill))
            .overlay {
                if let border = variant.borderColor {
                    shape.strokeBorder(border, lineWidth: variant.borderWidth)
                }
            }
            .accessibilityElement(children: .contain)
    }
}

#Preview("Standard") {
    Card {
        UsoolText(verbatim: "Your next lesson", style: .headline)
        UsoolText(verbatim: "A short description of one idea.", style: .bodyS, color: UsoolColor.Text.secondary)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Feature") {
    Card(.feature) {
        UsoolText(verbatim: "Next prayer", style: .kicker, color: UsoolColor.Text.onDarkMuted)
        UsoolText(verbatim: "ʿAsr", style: .display, color: UsoolColor.Text.onDark)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Tint gold") {
    Card(.tintGold) {
        UsoolText(verbatim: "Daily remembrance", style: .kicker, color: UsoolColor.Gold.s700)
        UsoolText(verbatim: "Send blessings on the Prophet ﷺ, ten times", style: .bodyXS, weight: .semibold)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Tint green") {
    Card(.tintGreen) {
        UsoolText(verbatim: "That's right.", style: .bodyS, weight: .bold, color: UsoolColor.Green.s900)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Outlined gold") {
    Card(.outlinedGold) {
        UsoolText(verbatim: "Dhuhr", style: .headline)
        UsoolText(verbatim: "12:41 PM", style: .bodyS, color: UsoolColor.Text.muted)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Narrow sides, AX5") {
    Card(sides: .narrowAtAccessibilitySizes) {
        UsoolText(verbatim: "A card of running text", style: .headline)
        UsoolText(
            verbatim: "Its words keep their width at the largest text size.", style: .bodyS,
            color: UsoolColor.Text.secondary
        )
    }
    .padding(UsoolSpace.scale[11])
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}

#Preview("Standard, AX3") {
    Card {
        UsoolText(verbatim: "Your next lesson", style: .headline)
        UsoolText(verbatim: "A short description of one idea.", style: .bodyS, color: UsoolColor.Text.secondary)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
