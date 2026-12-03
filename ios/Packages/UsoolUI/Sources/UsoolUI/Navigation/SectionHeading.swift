import SwiftUI
import UsoolDesign

/// A heading inside a lesson. It carries the header trait and its level, so the VoiceOver rotor can jump from
/// heading to heading and tell sections from sub-sections. An optional small gold kicker sits above it.
public struct SectionHeading: View {
    public enum Level: CaseIterable, Sendable {
        case section, subsection

        var textStyle: UsoolFont.Style { self == .section ? .titleS : .headline }
        var accessibilityLevel: AccessibilityHeadingLevel { self == .section ? .h2 : .h3 }
    }

    static var traits: AccessibilityTraits { .isHeader }

    private let text: String
    private let level: Level
    private let kicker: String?

    public init(_ text: String, level: Level = .section, kicker: String? = nil) {
        self.text = text
        self.level = level
        self.kicker = kicker
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            if let kicker {
                UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Gold.s700)
            }
            UsoolText(verbatim: text, style: level.textStyle)
                .accessibilityAddTraits(Self.traits)
                .accessibilityHeading(level.accessibilityLevel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Section") {
    SectionHeading("Why all three matter")
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("Sub-section") {
    SectionHeading("A smaller heading", level: .subsection)
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("With a kicker") {
    SectionHeading("What makes it valid", kicker: "The essentials")
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("Long, AX5") {
    ScrollView {
        SectionHeading("A heading long enough to wrap at the largest size", kicker: "The essentials").padding(22)
    }
    .background(UsoolColor.Brand.white)
    .dynamicTypeSize(.accessibility5)
}
#endif
