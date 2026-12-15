import SwiftUI

/// What the single-select controls (`Chip`, `OptionCard`) share.
enum ChoiceControl {
    /// A button that tells VoiceOver whether it is the chosen one.
    static func traits(isSelected: Bool) -> AccessibilityTraits {
        isSelected ? [.isButton, .isSelected] : .isButton
    }
}
