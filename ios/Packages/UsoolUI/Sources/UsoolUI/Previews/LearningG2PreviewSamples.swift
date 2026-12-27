#if DEBUG
import SwiftUI
import UsoolDesign

extension ContinueCard {
    static let sampleKicker = "Continue · Stage 3 Worship"
    static let sampleTitle = "Wudu: the ritual washing"
    static let sampleMeta = "Lesson 3 of 13 · 9 steps · about 6 min"

    /// The Today screen's example (prototype Home).
    static func sample(essentialLabel: String? = "Essential", progress: Double) -> ContinueCard {
        ContinueCard(
            kicker: sampleKicker, essentialLabel: essentialLabel, title: sampleTitle, meta: sampleMeta,
            progress: progress, action: {}
        )
    }
}

extension DimensionCard {
    /// The prototype's example values (illustrative, PRD §5.4).
    struct Sample {
        let name: String
        let sub: String
        let progress: Double
    }

    static let samples: [Sample] = [
        Sample(name: "Islam", sub: "Practice", progress: 0.30),
        Sample(name: "Iman", sub: "Faith", progress: 0.55),
        Sample(name: "Ihsan", sub: "Refinement", progress: 0.10),
    ]
}

/// The Daily remembrance row as Today composes it from `Card(.tintGold)`: text and counter side by side, 12 pt apart
/// (`Home.dc.html:88`); at accessibility sizes the counter drops under the text (03 §8). The screen owns this layout.
struct DailyRemembranceCardSample<Counter: View>: View {
    let counter: Counter
    @Environment(\.dynamicTypeSize) private var typeSize

    init(@ViewBuilder counter: () -> Counter) {
        self.counter = counter()
    }

    var body: some View {
        Card(.tintGold) {
            let texts = VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                UsoolText(verbatim: DhikrCounter.sampleKicker, style: .kicker, color: UsoolColor.Gold.s700)
                // Home.dc.html:91 declares line-height 1.4 on this line.
                UsoolText(
                    verbatim: DhikrCounter.sampleLine, style: .bodyXS, weight: .semibold, lineHeight: .declared
                )
            }
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                    texts
                    counter
                }
            } else {
                HStack(spacing: UsoolSpace.scale[6]) {
                    texts.frame(maxWidth: .infinity, alignment: .leading)
                    counter
                }
            }
        }
    }
}
#endif
