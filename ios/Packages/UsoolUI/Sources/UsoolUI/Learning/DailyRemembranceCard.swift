import SwiftUI
import UsoolDesign

/// Today's "Daily remembrance" card (`Home.dc.html` lines 87 to 94): the gold-tint card with the kicker and the line,
/// and the `DhikrCounter` beside them, under them at accessibility sizes (03 §8). The words and the count come from
/// the caller; the counter speaks its own value, so `counterLabel` is only the label part ("Count one blessing").
public struct DailyRemembranceCard: View {
    private let kicker: String
    private let line: String
    private let count: Int
    private let counterLabel: String
    private let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(kicker: String, line: String, count: Int, counterLabel: String, action: @escaping () -> Void) {
        self.kicker = kicker
        self.line = line
        self.count = count
        self.counterLabel = counterLabel
        self.action = action
    }

    public var body: some View {
        Card(.tintGold) {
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

    private var texts: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Gold.s700)
            // Home.dc.html:91 declares line-height 1.4 on this line.
            UsoolText(verbatim: line, style: .bodyXS, weight: .semibold, lineHeight: .declared)
        }
        .accessibilityElement(children: .combine)
    }

    private var counter: some View {
        DhikrCounter(count: count, accessibilityLabel: counterLabel, action: action)
    }
}

#if DEBUG
#Preview("Daily remembrance") {
    VStack(spacing: UsoolSpace.scale[8]) {
        DailyRemembranceCard(
            kicker: DhikrCounter.sampleKicker, line: DhikrCounter.sampleLine, count: 3,
            counterLabel: DhikrCounter.sampleLabel, action: {}
        )
        DailyRemembranceCard(
            kicker: DhikrCounter.sampleKicker, line: DhikrCounter.sampleLine, count: 10,
            counterLabel: DhikrCounter.sampleLabel, action: {}
        )
        .dynamicTypeSize(.accessibility3)
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}
#endif
