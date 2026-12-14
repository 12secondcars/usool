import SwiftUI
import UsoolDesign

/// A thin progress bar: green fill on the track, or gold (Today's three dimensions). The value is clamped to 0...1
/// and read to VoiceOver as "n percent". Green is `green.700` (`#007A00`) as in the frames; brand green is only for
/// the segmented lesson bars and the Opening bar on black.
public struct ProgressBar: View {
    public enum Style: CaseIterable, Sendable {
        case green, gold

        var fill: Color { self == .green ? UsoolColor.Green.s700 : UsoolColor.Brand.gold }
    }

    public enum Thickness: CaseIterable, Sendable {
        case compact, regular

        var points: CGFloat { self == .compact ? 5 : 6 }
    }

    static let trackColor = UsoolColor.track

    private let value: Double
    private let style: Style
    private let thickness: Thickness
    private let label: LocalizedStringKey?

    public init(
        value: Double,
        style: Style = .green,
        thickness: Thickness = .compact,
        accessibilityLabel: LocalizedStringKey? = nil
    ) {
        self.value = value
        self.style = style
        self.thickness = thickness
        self.label = accessibilityLabel
    }

    var clamped: Double {
        guard !value.isNaN else { return 0 }
        return min(max(value, 0), 1)
    }

    var percent: Int { Int((clamped * 100).rounded()) }

    var accessibilityText: String { String(localized: "\(percent) percent", bundle: .module) }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.xs, style: .continuous)
        shape
            .fill(Self.trackColor)
            .frame(height: thickness.points)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    shape.fill(style.fill).frame(width: proxy.size.width * clamped)
                }
            }
            .clipShape(shape)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isStaticText)
            .accessibilityLabel(label.map { Text($0) } ?? Text("Progress", bundle: .module))
            .accessibilityValue(accessibilityText)
    }
}

#Preview("Green") {
    VStack(spacing: 14) {
        ProgressBar(value: 0)
        ProgressBar(value: 0.27)
        ProgressBar(value: 1, thickness: .regular)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Gold") {
    VStack(spacing: 14) {
        ProgressBar(value: 0.6, style: .gold)
        ProgressBar(value: 0.45, style: .gold, thickness: .regular)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Clamped") {
    VStack(spacing: 14) {
        ProgressBar(value: 2)
        ProgressBar(value: -1)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ProgressBar(value: 0.27)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
