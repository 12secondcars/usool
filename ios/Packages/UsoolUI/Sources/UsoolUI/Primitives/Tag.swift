import SwiftUI
import UsoolDesign

public enum TagSchool: CaseIterable, Sendable {
    case hanafi, maliki, shafii, hanbali, unsure

    var colors: UsoolColor.SchoolColors {
        switch self {
        case .hanafi: UsoolColor.School.hanafi
        case .maliki: UsoolColor.School.maliki
        case .shafii: UsoolColor.School.shafii
        case .hanbali: UsoolColor.School.hanbali
        case .unsure: UsoolColor.School.unsure
        }
    }
}

/// A short label chip. The text is always shown, so colour is never the only signal.
public struct Tag: View {
    public enum Variant: Hashable, Sendable {
        case essential, recommended, neutral
        case school(TagSchool)

        static let all: [Variant] = [.essential, .recommended]
            + TagSchool.allCases.map { Variant.school($0) } + [.neutral]

        var fill: Color {
            switch self {
            case .essential: UsoolColor.Surface.greenTint
            case .recommended: UsoolColor.Surface.goldTint
            case .neutral: UsoolColor.Surface.muted
            case .school(let school): school.colors.fill
            }
        }

        var foreground: Color {
            switch self {
            case .essential: UsoolColor.Green.s700
            case .recommended: UsoolColor.Gold.s700
            case .neutral: UsoolColor.Text.muted
            case .school(let school): school.colors.solid
            }
        }
    }

    /// The two tag sizes in the frames. Standard is `padding: 4px 8px` (Home, Tour, Wudu; Path has `3px 7px`). The
    /// imam tags in the Schools frame are `padding: 5px 10px; border-radius: 9px`. The scale has no 5 and no 9, so
    /// the imam size takes the nearest tokens: 4 above and below (`scale[2]`; 5 is halfway between it and 6) and
    /// radius 8 (`UsoolRadius.s`), with the frame's 10 at the sides (`scale[5]`).
    public enum Size: Hashable, Sendable {
        case standard, imam

        var horizontalPadding: CGFloat { self == .imam ? UsoolSpace.scale[5] : UsoolSpace.scale[4] }
        var verticalPadding: CGFloat { UsoolSpace.scale[2] }
        var cornerRadius: CGFloat { UsoolRadius.s }
    }

    private let content: Content
    private let variant: Variant
    private let size: Size

    private enum Content {
        case key(LocalizedStringKey)
        case verbatim(String)
    }

    public init(_ text: LocalizedStringKey, variant: Variant, size: Size = .standard) {
        self.content = .key(text)
        self.variant = variant
        self.size = size
    }

    /// A label that is already a finished string (looked up in the String Catalog by the caller).
    public init(verbatim text: String, variant: Variant, size: Size = .standard) {
        self.content = .verbatim(text)
        self.variant = variant
        self.size = size
    }

    @ViewBuilder private var label: some View {
        switch content {
        case .key(let key): UsoolText(key, style: .micro, color: variant.foreground)
        case .verbatim(let text): UsoolText(verbatim: text, style: .micro, color: variant.foreground)
        }
    }

    public var body: some View {
        label
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, size.verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous).fill(variant.fill)
            )
            .accessibilityElement(children: .combine)
    }
}

#Preview("Essential and Recommended") {
    HStack {
        Tag("Essential", variant: .essential)
        Tag("Recommended", variant: .recommended)
        Tag("4 units", variant: .neutral)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Schools") {
    VStack(alignment: .leading, spacing: 8) {
        Tag("Hanafi", variant: .school(.hanafi))
        Tag("Maliki", variant: .school(.maliki))
        Tag("Shafiʿi", variant: .school(.shafii))
        Tag("Hanbali", variant: .school(.hanbali))
        Tag("Not sure yet", variant: .school(.unsure))
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Imam size") {
    VStack(alignment: .leading, spacing: 8) {
        Tag("Hanafi", variant: .school(.hanafi), size: .imam)
        Tag("Maliki", variant: .school(.maliki), size: .imam)
        Tag("Shafiʿi", variant: .school(.shafii), size: .imam)
        Tag("Hanbali", variant: .school(.hanbali), size: .imam)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    VStack(alignment: .leading, spacing: 8) {
        Tag("Essential", variant: .essential)
        Tag("Recommended", variant: .recommended)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
