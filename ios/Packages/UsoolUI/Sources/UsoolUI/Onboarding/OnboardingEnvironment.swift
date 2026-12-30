import Accessibility
import SwiftUI

/// Two inputs the tour overlay reads from the environment so previews and tests can set them. Neither is public:
/// a screen never needs them, because the real values are the defaults.
extension EnvironmentValues {
    /// Where the overlay sends the announcement for a new stop. The default tells VoiceOver
    /// (`AccessibilityNotification.Announcement`); a test passes a closure that records instead.
    @Entry var tourAnnouncer = TourAnnouncer.voiceOver

    /// Reduce Motion as the overlay should treat it. `nil` follows the system setting (`accessibilityReduceMotion`
    /// is read-only in the environment, so a preview or a test cannot set that one).
    @Entry var tourReduceMotion: Bool?
}

/// What happens with the words announced when the tour moves to another stop.
struct TourAnnouncer: Sendable {
    let announce: @MainActor @Sendable (AttributedString) -> Void

    static let voiceOver = TourAnnouncer { text in
        AccessibilityNotification.Announcement(text).post()
    }
}
