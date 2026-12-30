import SwiftUI
import Testing
@testable import UsoolUI

/// The box focuses the field when tapped (G2-65), in its own file to stay within the lint limits.
extension PlacePickerTests {
    /// The closure each tap gesture in a view runs: SwiftUI's `TapGestureModifier` keeps it in its `action`.
    private static func tapActions(in view: Any) -> [@MainActor () -> Void] {
        var found: [@MainActor () -> Void] = []
        ViewProbe.walk(view) { node, _ in
            guard String(reflecting: type(of: node)).hasSuffix(".TapGestureModifier") else { return }
            for child in Mirror(reflecting: node).children where child.label == "action" {
                if let action = ViewProbe.closure(child.value) { found.append(action) }
            }
        }
        return found
    }

    /// What this proves: the box carries one tap gesture, and its action calls `focusRequested` only when the field is
    /// enabled. It does not prove the field becomes first responder (`isFocused = true` is not read here: a
    /// `FocusState` can only be read inside a window), so the name says what is read.
    @Test func theTapGestureRequestsFocusOnlyWhenEnabled() throws {
        for (isEnabled, expected) in [(true, 1), (false, 0)] {
            var requests = 0
            let field = PlacePickerField(
                label: PreviewSamples.placeFieldLabel, text: .constant(""), isEnabled: isEnabled,
                focusRequested: { requests += 1 }
            )
            let actions = Self.tapActions(in: field)
            #expect(actions.count == 1, "the box carries \(actions.count) tap actions")
            actions.first?()
            #expect(requests == expected, "enabled \(isEnabled): focus was requested \(requests) times")
        }
        // Positive control: the reader finds a tap action on a view that has one, runs it, and finds none otherwise.
        var tapped = 0
        let tappable = Text(verbatim: "x").onTapGesture { tapped += 1 }
        let controlActions = Self.tapActions(in: tappable)
        #expect(controlActions.count == 1)
        controlActions.first?()
        #expect(tapped == 1)
        #expect(Self.tapActions(in: Text(verbatim: "x")).isEmpty)
    }
}
