import SwiftUI
import UsoolDesign

/// A test seam: SwiftUI's `isFocused` can only be read, so a snapshot or pixel test sets this to draw the ring.
private struct ForcesFocusRingKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var usoolForcesFocusRing: Bool {
        get { self[ForcesFocusRingKey.self] }
        set { self[ForcesFocusRingKey.self] = newValue }
    }
}

/// Full Keyboard Access and Switch Control focus ring: 3 pt `brand.blue`, 2 pt offset (03 §6).
struct FocusRing<RingShape: Shape>: ViewModifier {
    static var lineWidth: CGFloat { 3 }
    static var offset: CGFloat { 2 }

    let shape: RingShape
    @Environment(\.isFocused) private var isFocused
    @Environment(\.usoolForcesFocusRing) private var forcesRing

    func body(content: Content) -> some View {
        content.overlay {
            if isFocused || forcesRing {
                shape
                    .stroke(UsoolColor.Ring.focus, lineWidth: Self.lineWidth)
                    .padding(-(Self.offset + Self.lineWidth / 2))
                    .accessibilityHidden(true)
            }
        }
    }
}

extension View {
    func usoolFocusRing(_ shape: some Shape) -> some View {
        modifier(FocusRing(shape: shape))
    }
}
