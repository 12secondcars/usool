import SwiftUI
import UsoolDesign

/// How much a step matters. Its label is always shown as text, so colour is never the only signal.
public enum StepLevel: CaseIterable, Sendable {
    case essential, recommended

    var label: String {
        switch self {
        case .essential: String(localized: "Essential", bundle: .module)
        case .recommended: String(localized: "Recommended", bundle: .module)
        }
    }

    var tagVariant: Tag.Variant { self == .essential ? .essential : .recommended }
}

/// One numbered step of a how-to (wudu, ghusl): a green number badge, the title, how many times, an
/// Essential or Recommended tag, and the instruction. With neither a count nor a level it lays out compactly, as in
/// the ghusl steps. Everything comes in from reviewed content.
public struct StepCard: View {
    private let number: Int
    private let title: String
    private let count: String?
    private let level: StepLevel?
    private let text: String
    @ScaledMetric(relativeTo: .body) private var detailedBadge: CGFloat = 36
    @ScaledMetric(relativeTo: .body) private var compactBadge: CGFloat = 32
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(number: Int, title: String, count: String? = nil, level: StepLevel? = nil, text: String) {
        self.number = number
        self.title = title
        self.count = count
        self.level = level
        self.text = text
    }

    var isCompact: Bool { count == nil && level == nil }

    var numberLabel: String { String(localized: "Step \(number)", bundle: .module) }

    private func badge(size: CGFloat) -> some View {
        UsoolText(
            verbatim: "\(number)", style: .body, weight: .extrabold, color: UsoolColor.Text.onDark, alignment: .center
        )
        .frame(width: size, height: size)
        .background(Circle().fill(UsoolColor.Green.s700))
        .accessibilityLabel(numberLabel)
    }

    private var titleAndCount: some View {
        VStack(alignment: .leading, spacing: 0) {
            UsoolText(verbatim: title, style: .headline)
            if let count {
                UsoolText(verbatim: count, style: .captionS, weight: .bold, color: UsoolColor.Gold.s700)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One row at default size (badge, title and count, tag). At accessibility sizes the row would leave the title a
    /// narrow column and break words, so it stacks: the badge, then the title and count, then the tag (03 §8).
    @ViewBuilder private var header: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                badge(size: detailedBadge)
                titleAndCount
                if let level {
                    Tag(verbatim: level.label, variant: level.tagVariant)
                }
            }
        } else {
            HStack(alignment: .center, spacing: UsoolSpace.scale[6]) {
                badge(size: detailedBadge)
                titleAndCount
                if let level {
                    Tag(verbatim: level.label, variant: level.tagVariant)
                }
            }
        }
    }

    /// Badge beside the title and instruction; stacked above them at accessibility sizes, for the same reason as the
    /// header (03 §8).
    @ViewBuilder private var compactLayout: some View {
        let words = VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            UsoolText(verbatim: title, style: .bodyL, weight: .extrabold)
            RichText(text, style: .bodyXS)
        }
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                badge(size: compactBadge)
                words
            }
        } else {
            HStack(alignment: .top, spacing: UsoolSpace.scale[6]) {
                badge(size: compactBadge)
                words
            }
        }
    }

    public var body: some View {
        Card {
            if isCompact {
                compactLayout
            } else {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                    header
                    RichText(text, style: .bodyS)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Essential") {
    StepCard(number: 1, title: "Step title", count: "Once", level: .essential, text: "What to do in this step.")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Recommended") {
    StepCard(number: 2, title: "Step title", count: "3 times", level: .recommended, text: "What to do in this step.")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Compact") {
    StepCard(number: 5, title: "A short step title", text: "What to do in this step, in a sentence or two.")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Long text, AX5") {
    ScrollView {
        StepCard(
            number: 6, title: "A step with a longer title", count: "3 times", level: .essential,
            text: "What to do in this step, written long enough that it wraps over many lines at the largest size."
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
