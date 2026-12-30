import SwiftUI
import Testing
import UIKit

/// One accessibility element as the hosted view exposes it to UIKit: what VoiceOver would be given.
struct AccessibilityNode {
    let label: String?
    let value: String?
    let traits: UIAccessibilityTraits
    let isElement: Bool
    /// The element's frame on screen, in points: what a finger can hit. SwiftUI leaves `accessibilityFrame` empty in a
    /// hosted view and gives the same rectangle as the element's `accessibilityPath`, which is read here.
    let frame: CGRect
}

/// The automation flag XCUITest and the Accessibility Inspector use. SwiftUI builds its accessibility tree only when it
/// is on, so a plain test process sees none. The two functions are private symbols of `libAccessibility`, looked up at
/// run time (test code only).
enum AutomationFlag {
    private typealias Setter = @convention(c) (Int32) -> Void
    private typealias Getter = @convention(c) () -> UInt8

    static let setterName = "_AXSSetAutomationEnabled"
    static let getterName = "_AXSAutomationEnabled"

    private static func symbol(_ name: String) -> UnsafeMutableRawPointer? {
        guard let handle = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW) else { return nil }
        return dlsym(handle, name)
    }

    /// The flag as it is now, or `nil` when the getter symbol is missing.
    static func current(getter: String = getterName) -> Bool? {
        symbol(getter).map { unsafeBitCast($0, to: Getter.self)() != 0 }
    }

    /// Runs `body` with the flag on and puts the flag back as it was found, whatever `body` does. When the setter
    /// symbol is missing, the tree cannot be built: this records an issue (so a test using the reader fails loudly
    /// instead of passing on an empty tree) and runs `body` anyway.
    @MainActor
    static func whileEnabled<T>(
        setter: String = setterName, getter: String = getterName, sourceLocation: SourceLocation = #_sourceLocation,
        _ body: () -> T
    ) -> T {
        guard let set = symbol(setter).map({ unsafeBitCast($0, to: Setter.self) }) else {
            Issue.record(
                "The private symbol \(setter) is missing, so no accessibility tree can be read.",
                sourceLocation: sourceLocation
            )
            return body()
        }
        // When the getter is gone the flag is put back to off, which is its state in a plain test process.
        let before: Int32 = current(getter: getter) == true ? 1 : 0
        set(1)
        defer { set(before) }
        return body()
    }
}

/// Hosts a view in a window and reads the accessibility elements it attaches (label, value, traits), instead of
/// a constant the view also reads. The automation flag is on only while it reads, and is restored afterwards. It
/// returns no nodes when the host exposes no tree, so a caller must pair it with a count check or a positive control
/// (a view known to carry a trait); a missing private symbol is recorded as an issue.
@MainActor
func accessibilityNodes<V: View>(
    of view: V, width: CGFloat = 375, textSize: SnapshotTextSize = .standard,
    sourceLocation: SourceLocation = #_sourceLocation
) -> [AccessibilityNode] {
    withAccessibilityElements(of: view, width: width, textSize: textSize, sourceLocation: sourceLocation) { objects in
        objects.map { object in
            AccessibilityNode(
                label: object.accessibilityLabel, value: object.accessibilityValue,
                traits: object.accessibilityTraits, isElement: true,
                frame: object.accessibilityPath?.bounds ?? object.accessibilityFrame
            )
        }
    }
}

/// The live accessibility elements themselves (NSObjects), for a test that calls `accessibilityActivate()` or reads
/// `accessibilityActivationPoint`. They are valid only inside `body`: the window and the automation flag go away
/// when it returns.
@MainActor
func withAccessibilityElements<V: View, T>(
    of view: V, width: CGFloat = 375, textSize: SnapshotTextSize = .standard,
    sourceLocation: SourceLocation = #_sourceLocation, _ body: ([NSObject]) -> T
) -> T {
    AutomationFlag.whileEnabled(sourceLocation: sourceLocation) {
        let (window, controller) = hostedController(view, width: width, textSize: textSize)
        defer { window?.isHidden = true }
        controller.view.layoutIfNeeded()
        var objects: [NSObject] = []
        collect(from: controller.view, into: &objects, depth: 0)
        return body(objects)
    }
}

@MainActor
private func collect(from object: NSObject, into nodes: inout [NSObject], depth: Int) {
    guard depth < 40 else { return }
    if object.isAccessibilityElement {
        nodes.append(object)
        return
    }
    if let children = object.accessibilityElements {
        for case let child as NSObject in children { collect(from: child, into: &nodes, depth: depth + 1) }
        return
    }
    let count = object.accessibilityElementCount()
    if count != NSNotFound, count > 0 {
        for index in 0..<count {
            if let child = object.accessibilityElement(at: index) as? NSObject {
                collect(from: child, into: &nodes, depth: depth + 1)
            }
        }
        return
    }
    if let view = object as? UIView {
        for subview in view.subviews { collect(from: subview, into: &nodes, depth: depth + 1) }
    }
}
