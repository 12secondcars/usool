import SwiftUI

/// What the single-select controls (`Chip`, `OptionCard`) share.
enum ChoiceControl {
    /// A button that tells VoiceOver whether it is the chosen one.
    static func traits(isSelected: Bool) -> AccessibilityTraits {
        isSelected ? [.isButton, .isSelected] : .isButton
    }

    /// A control is live only when its own flag and its ancestors (`.disabled(true)` further up) both allow it.
    static func isActive(isEnabled: Bool, environmentEnabled: Bool) -> Bool {
        UsoolEnabled.combined(isEnabled, environmentEnabled)
    }
}
