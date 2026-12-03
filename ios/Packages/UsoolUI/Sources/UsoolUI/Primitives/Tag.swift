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

    private let text: LocalizedStringKey
    private let variant: Variant

    public init(_ text: LocalizedStringKey, variant: Variant) {
        self.text = text
        self.variant = variant
    }

    public var body: some View {
        UsoolText(text, style: .micro, color: variant.foreground)
            .padding(.horizontal, UsoolSpace.scale[5])
            .padding(.vertical, UsoolSpace.scale[2])
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.s, style: .continuous).fill(variant.fill)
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

#Preview("AX3") {
    VStack(alignment: .leading, spacing: 8) {
        Tag("Essential", variant: .essential)
        Tag("Recommended", variant: .recommended)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
