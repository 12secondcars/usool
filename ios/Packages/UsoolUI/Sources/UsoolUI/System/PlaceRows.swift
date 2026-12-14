import SwiftUI
import UsoolDesign

/// What one suggestion says: a title and, under it, the region. Read as one element. A fixed `isEnabled` is for the
/// static faces; a live row reads it from the environment.
struct PlaceRowContent: View {
    let suggestion: PlaceSuggestion
    var isEnabled: Bool?
    @Environment(\.isEnabled) private var environmentEnabled

    var body: some View {
        let enabled = isEnabled ?? environmentEnabled
        VStack(alignment: .leading, spacing: PlacePickerMetrics.textSpacing) {
            UsoolText(
                verbatim: suggestion.title, style: .bodyS, weight: .bold,
                color: enabled ? PlacePickerMetrics.labelColor : PlacePickerMetrics.disabledText
            )
            UsoolText(
                verbatim: suggestion.subtitle, style: .captionS,
                color: enabled ? PlacePickerMetrics.subtitleColor : PlacePickerMetrics.disabledText
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The white rounded box around a suggestion, in a given pressed and enabled state: 0.82 opacity while pressed, the
/// focus ring, and the muted fill and text every disabled control in the kit shows.
struct PlaceRowChrome<Label: View>: View {
    let isPressed: Bool
    let isEnabled: Bool
    @ViewBuilder let label: Label
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
        label
            .padding(.horizontal, PlacePickerMetrics.rowHorizontalPadding)
            .padding(.vertical, PlacePickerMetrics.rowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: PlacePickerMetrics.rowMinimumHeight, alignment: .leading)
            .background(shape.fill(PlaceRowStyle.fill(isEnabled: isEnabled)))
            .overlay(shape.strokeBorder(PlacePickerMetrics.fieldBorder, lineWidth: PlacePickerMetrics.borderWidth))
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(PlaceRowStyle.opacity(isPressed: isPressed, isEnabled: isEnabled))
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

struct PlaceRowStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        isEnabled && isPressed ? UsoolMotion.pressOpacity : 1
    }

    static func fill(isEnabled: Bool) -> Color {
        isEnabled ? UsoolColor.Surface.card : UsoolColor.Surface.muted
    }

    func makeBody(configuration: Configuration) -> some View {
        PlaceRowChrome(isPressed: configuration.isPressed, isEnabled: isEnabled) { configuration.label }
    }
}
