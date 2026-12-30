import SwiftUI
import UsoolDesign

/// The words VoiceOver hears for "step n of m" in onboarding, from one generic key shared by the Welcome steps and
/// the tour. The visible words come from the caller (they are approved copy); only the spoken form lives here.
enum OnboardingStepPosition {
    static func spoken(step: Int, count: Int, locale: Locale) -> String {
        String(
            localized: "onboarding.step.position", defaultValue: "Step \(step) of \(count)", bundle: .module,
            locale: locale
        )
    }
}

/// A text button whose label is a finished string (the caller's, from the String Catalog or the content pack): a
/// green pill (primary, 56 pt) or a white pill (secondary, 44 pt), with an optional arrow after the words. The pill,
/// the 0.82 press, the focus ring and the disabled look all come from `UsoolButton`'s own chrome, so the two cannot
/// drift apart.
struct OnboardingActionButton: View {
    private let title: String
    private let variant: UsoolButton.Variant
    private let trailingSymbol: String?
    private let isEnabled: Bool
    private let action: () -> Void

    init(
        title: String, variant: UsoolButton.Variant, trailingSymbol: String? = nil, isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.trailingSymbol = trailingSymbol
        self.isEnabled = isEnabled
        self.action = action
    }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the button is hosted.
    func trigger() {
        guard isEnabled else { return }
        action()
    }

    var body: some View {
        Button(action: trigger) {
            OnboardingActionLabel(title: title, variant: variant, trailingSymbol: trailingSymbol, isEnabled: nil)
        }
        .buttonStyle(UsoolButtonStyle(variant: variant))
        .disabled(!isEnabled)
    }
}

private struct OnboardingActionLabel: View {
    let title: String
    let variant: UsoolButton.Variant
    let trailingSymbol: String?
    /// `nil` follows the environment (a real button); a value fixes the state (previews and snapshots).
    let isEnabled: Bool?
    @Environment(\.isEnabled) private var environmentEnabled

    var body: some View {
        let color = variant.foreground(isEnabled: isEnabled ?? environmentEnabled)
        HStack(spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: title, style: variant.textStyle, weight: .bold, color: color, alignment: .center)
            if let trailingSymbol {
                Image(systemName: trailingSymbol)
                    .imageScale(.medium)
                    .fontWeight(.bold)
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// An action in a fixed state (previews and snapshots).
struct OnboardingActionFace: View {
    let title: String
    let variant: UsoolButton.Variant
    let trailingSymbol: String?
    let isPressed: Bool
    let isEnabled: Bool

    var body: some View {
        UsoolButtonChrome(variant: variant, isPressed: isPressed, isEnabled: isEnabled) {
            OnboardingActionLabel(
                title: title, variant: variant, trailingSymbol: trailingSymbol, isEnabled: isEnabled
            )
        }
    }
}
