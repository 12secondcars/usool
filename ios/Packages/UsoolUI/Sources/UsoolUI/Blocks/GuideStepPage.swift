import SwiftUI
import UsoolDesign

/// One step of a how-to at reading distance, for guide mode (PRD 6.7, "Step through it"; a new screen with no
/// frame, approved by Josh on 31 Dec 2026): the step's green number badge and its Essential or Recommended tag, the
/// title at display size, how many times, and the instruction in large type. The same parts as `StepCard`, larger,
/// for a phone propped by the sink. Everything comes in from reviewed content.
public struct GuideStepPage: View {
    private let number: Int
    private let title: String
    private let count: String?
    private let level: StepLevel?
    private let text: String
    @ScaledMetric(relativeTo: .title) private var badgeSize: CGFloat = 56
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(number: Int, title: String, count: String? = nil, level: StepLevel? = nil, text: String) {
        self.number = number
        self.title = title
        self.count = count
        self.level = level
        self.text = text
    }

    var numberLabel: String { String(localized: "Step \(number)", bundle: .module) }

    private var badge: some View {
        UsoolText(
            verbatim: "\(number)", style: .titleM, weight: .extrabold, color: UsoolColor.Text.onDark,
            alignment: .center
        )
        .frame(width: badgeSize, height: badgeSize)
        .background(Circle().fill(UsoolColor.Green.s700))
        .accessibilityLabel(numberLabel)
    }

    @ViewBuilder private var tag: some View {
        if let level {
            Tag(verbatim: level.label, variant: level.tagVariant)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[8]) {
            // Side by side, centred on the badge; stacked at accessibility sizes (03 §8). One layout that changes its
            // arrangement, so the badge and tag stay the same views as the text grows.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[4]))
                : AnyLayout(HStackLayout(spacing: UsoolSpace.scale[6]))
            layout { badge; tag }
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                UsoolText(verbatim: title, style: .display)
                if let count {
                    UsoolText(verbatim: count, style: .headline, weight: .bold, color: UsoolColor.Gold.s700)
                }
            }
            RichText(text, style: .titleS, weight: .regular, lineHeight: .natural)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Essential, 3 times") {
    GuideStepPage(
        number: 5, title: "Step title", count: "3 times", level: .essential,
        text: "What to do in this step, in a sentence or two."
    )
    .padding(22)
}

#Preview("No count or level") {
    GuideStepPage(number: 2, title: "A short step title", text: "What to do in this step, in a sentence or two.")
        .padding(22)
}
#endif
