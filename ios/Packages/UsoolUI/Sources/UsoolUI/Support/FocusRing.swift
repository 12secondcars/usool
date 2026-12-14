import SwiftUI
import UsoolDesign

/// A test seam: SwiftUI's `isFocused` can only be read, so a snapshot or pixel test sets this to draw the ring.
/// It is only the fallback when a parent passes no explicit focus, so a test override never beats a parent's real focus.
private struct ForcesFocusRingKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var usoolForcesFocusRing: Bool {
        get { self[ForcesFocusRingKey.self] }
        set { self[ForcesFocusRingKey.self] = newValue }
    }
}

/// Full Keyboard Access and Switch Control focus ring: 3 pt `brand.blue`, 2 pt offset (03 §6). Drawn outside the
/// view's bounds, so it never moves the layout.
///
/// By default the ring follows the environment's focus (a focusable control such as a button). A parent that owns
/// the focus of a child, such as a text field's `@FocusState`, passes it in as `isFocused`.
struct FocusRing<RingShape: Shape>: ViewModifier {
    static var lineWidth: CGFloat { 3 }
    static var offset: CGFloat { 2 }
    static var color: Color { UsoolColor.Ring.focus }

    let shape: RingShape
    var isFocused: Bool?
    @Environment(\.isFocused) private var environmentFocus
    @Environment(\.usoolForcesFocusRing) private var forcesRing

    func body(content: Content) -> some View {
        content.overlay {
            if isFocused ?? (environmentFocus || forcesRing) {
                shape
                    .stroke(Self.color, lineWidth: Self.lineWidth)
                    .padding(-(Self.offset + Self.lineWidth / 2))
                    .accessibilityHidden(true)
            }
        }
    }
}

extension View {
    /// - Parameter isFocused: pass the focus a parent tracks; `nil` follows the environment.
    func usoolFocusRing(_ shape: some Shape, isFocused: Bool? = nil) -> some View {
        modifier(FocusRing(shape: shape, isFocused: isFocused))
    }
}
