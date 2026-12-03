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

/// A surface for one idea. Content comes in as a view builder; the card supplies the fill, border, radius
/// (continuous corners) and padding.
public struct Card<Content: View>: View {
    private let variant: CardVariant
    private let content: Content

    public init(_ variant: CardVariant = .standard, @ViewBuilder content: () -> Content) {
        self.variant = variant
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: variant.cornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) { content }
            .padding(variant.padding)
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

#Preview("Standard, AX3") {
    Card {
        UsoolText(verbatim: "Your next lesson", style: .headline)
        UsoolText(verbatim: "A short description of one idea.", style: .bodyS, color: UsoolColor.Text.secondary)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
