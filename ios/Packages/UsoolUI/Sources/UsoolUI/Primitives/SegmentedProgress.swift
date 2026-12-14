import SwiftUI
import UsoolDesign

/// A row of short segments, one per step (the quiz): finished steps are green, the current one gold, the rest grey.
/// Colour is never the only signal: VoiceOver reads the position in words ("Question 2 of 3"), in the environment's
/// locale. A bar with no segments is hidden from VoiceOver.
public struct SegmentedProgress: View {
    public enum State: Equatable, Sendable {
        case done, current, todo

        var fill: Color {
            switch self {
            case .done: UsoolColor.Brand.green
            case .current: UsoolColor.Brand.gold
            case .todo: UsoolColor.Border.default
            }
        }
    }

    static var segmentHeight: CGFloat { 5 }

    private let count: Int
    private let current: Int
    private let label: LocalizedStringResource?
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - count: how many segments.
    ///   - current: the zero-based index of the current step. Pass `count` (or more) when every step is done.
    public init(count: Int, current: Int, accessibilityLabel: LocalizedStringResource? = nil) {
        self.count = max(count, 0)
        self.current = max(current, 0)
        self.label = accessibilityLabel
    }

    static func states(count: Int, current: Int) -> [State] {
        let total = max(count, 0)
        let index = max(current, 0)
        return (0..<total).map { position in
            if position < index { .done } else if position == index { .current } else { .todo }
        }
    }

    var states: [State] { Self.states(count: count, current: current) }

    /// A bar with no segments has nothing to say, so VoiceOver skips it.
    var isHiddenFromVoiceOver: Bool { count == 0 }

    /// What VoiceOver reads as the value. A bar with no segments has nothing to say, so it speaks nothing (zero
    /// never reaches the plural string).
    static func spokenValue(count: Int, current: Int, locale: Locale) -> String {
        let total = max(count, 0)
        guard total > 0 else { return "" }
        if max(current, 0) >= total {
            return String(localized: "All \(total) questions answered", bundle: .module, locale: locale)
        }
        return String(localized: "Question \(max(current, 0) + 1) of \(total)", bundle: .module, locale: locale)
    }

    public var body: some View {
        HStack(spacing: UsoolSpace.scale[2]) {
            ForEach(Array(states.enumerated()), id: \.offset) { _, state in
                RoundedRectangle(cornerRadius: UsoolRadius.xs, style: .continuous)
                    .fill(state.fill)
                    .frame(height: Self.segmentHeight)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel(label.map { Text($0) } ?? Text("Progress", bundle: .module))
        .accessibilityValue(Self.spokenValue(count: count, current: current, locale: locale))
        .accessibilityHidden(isHiddenFromVoiceOver)
    }
}

#Preview("Question 1 of 3") {
    SegmentedProgress(count: 3, current: 0)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Question 2 of 3") {
    SegmentedProgress(count: 3, current: 1)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Question 3 of 3") {
    SegmentedProgress(count: 3, current: 2)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("All done") {
    SegmentedProgress(count: 3, current: 3)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Seven steps, AX3") {
    SegmentedProgress(count: 7, current: 4)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
