import SwiftUI
import UsoolDesign

/// One of Today's "three dimensions" (Islam, Iman, Ihsan): a name, a sub-label and a gold progress bar. The whole card
/// is one button. The caller works out the share (PRD §5.4) and passes it in as 0 to 1; the card only shows it and
/// reads it to VoiceOver as "n percent". Names come from the content pack or the String Catalog.
public struct DimensionCard: View {
    static var minimumHeight: CGFloat { 44 }
    static var cornerRadius: CGFloat { UsoolRadius.l }
    static var barStyle: ProgressBar.Style { .gold }
    static var traits: AccessibilityTraits { .isButton }

    private let name: String
    private let subLabel: String
    private let progress: Double
    private let action: () -> Void

    public init(name: String, subLabel: String, progress: Double, action: @escaping () -> Void) {
        self.name = name
        self.subLabel = subLabel
        self.progress = progress
        self.action = action
    }

    func trigger() { action() }

    var accessibilityProgress: String { ProgressBar(value: progress).accessibilityText }

    var spokenLabel: String { "\(name), \(subLabel)" }

    public var body: some View {
        Button(action: trigger) {
            DimensionCardContent(name: name, subLabel: subLabel, progress: progress)
        }
        .buttonStyle(PressableSurfaceStyle(cornerRadius: Self.cornerRadius))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityValue(accessibilityProgress)
        .accessibilityAddTraits(Self.traits)
    }
}

private struct DimensionCardContent: View {
    let name: String
    let subLabel: String
    let progress: Double

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: DimensionCard.cornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            UsoolText(verbatim: name, style: .body, weight: .extrabold)
            UsoolText(verbatim: subLabel, style: .micro, weight: .regular, color: UsoolColor.Text.muted)
            ProgressBar(value: progress, style: DimensionCard.barStyle)
        }
        .padding(UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, minHeight: DimensionCard.minimumHeight, alignment: .topLeading)
        .background(shape.fill(UsoolColor.Surface.card))
        .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
    }
}

/// A dimension card in a fixed state (previews and snapshots).
struct DimensionCardFace: View {
    let name: String
    let subLabel: String
    let progress: Double
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(cornerRadius: DimensionCard.cornerRadius, isPressed: isPressed) {
            DimensionCardContent(name: name, subLabel: subLabel, progress: progress)
        }
    }
}

#if DEBUG
#Preview("Three side by side") {
    DimensionCardRow {
        ForEach(DimensionCard.samples, id: \.name) { item in
            DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
        }
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Three across, xxxLarge, stacks") {
    DimensionCardRow {
        ForEach(DimensionCard.samples, id: \.name) { item in
            DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
        }
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.xxxLarge)
}

#Preview("Empty and full") {
    HStack(alignment: .top, spacing: UsoolSpace.scale[5]) {
        DimensionCard(name: "Islam", subLabel: "Practice", progress: 0, action: {})
        DimensionCard(name: "Iman", subLabel: "Faith", progress: 1, action: {})
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    DimensionCardFace(name: "Islam", subLabel: "Practice", progress: 0.3, isPressed: true)
        .frame(width: 140)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3, stacked") {
    ScrollView {
        VStack(spacing: UsoolSpace.scale[5]) {
            ForEach(DimensionCard.samples, id: \.name) { item in
                DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
            }
        }
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
