import SwiftUI
import UsoolDesign

/// The "Key points" card at the end of a lesson: a green tint, a kicker and a short bulleted list. Text comes in
/// from reviewed content.
public struct KeyPoints: View {
    private let items: [String]

    public init(_ items: [String]) {
        self.items = items
    }

    static var title: String { String(localized: "Key points", bundle: .module) }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            UsoolText(verbatim: Self.title, style: .kicker, color: UsoolColor.Green.s700)
                .accessibilityAddTraits(.isHeader)
            MarkedList(items: items, marker: .bullet)
        }
        .padding(UsoolSpace.scale[8])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: UsoolRadius.xl, style: .continuous).fill(UsoolColor.Surface.greenTint)
        )
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Five points") {
    KeyPoints([
        "The first point in a sentence.",
        "A second point.",
        "A third point that is long enough to wrap onto a second line.",
        "A fourth point.",
        "A fifth point.",
    ])
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Three points, AX5") {
    ScrollView {
        KeyPoints(["The first point in a sentence.", "A second point.", "A third point."]).padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
