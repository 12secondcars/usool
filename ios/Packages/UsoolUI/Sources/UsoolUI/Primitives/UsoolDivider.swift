import SwiftUI
import UsoolDesign

/// A 1 pt rule in `border.subtle`. The prototype used two near-identical greys (`#E6E4DD`, `#E7E5DE`); there is
/// one here. Decorative, so VoiceOver skips it.
public struct UsoolDivider: View {
    static let color = UsoolColor.Border.subtle
    static let thickness: CGFloat = 1

    public init() {}

    public var body: some View {
        Rectangle()
            .fill(Self.color)
            .frame(height: Self.thickness)
            .accessibilityHidden(true)
    }
}

#Preview("Between text") {
    VStack(alignment: .leading, spacing: 12) {
        UsoolText(verbatim: "Above", style: .body)
        UsoolDivider()
        UsoolText(verbatim: "Below", style: .body)
    }
    .padding(20)
    .background(UsoolColor.Surface.card)
}
