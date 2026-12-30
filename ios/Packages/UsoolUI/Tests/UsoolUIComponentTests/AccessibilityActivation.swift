import UIKit

/// Activates the accessibility element with a label, as VoiceOver's double tap does, in a hosted view. Pairs with
/// `accessibilityNodes(of:)` (which reads the tree): this one acts on it. Returns whether an element was found and
/// accepted the activation, so a caller's test fails when the element is missing instead of passing on nothing.
@MainActor
func activateAccessibilityElement(labelled label: String, in root: NSObject) -> Bool {
    func find(_ object: NSObject, depth: Int) -> NSObject? {
        guard depth < 40 else { return nil }
        if object.isAccessibilityElement { return object.accessibilityLabel == label ? object : nil }
        if let children = object.accessibilityElements {
            return children.compactMap { $0 as? NSObject }.lazy.compactMap { find($0, depth: depth + 1) }.first
        }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0..<count).lazy
                .compactMap { object.accessibilityElement(at: $0) as? NSObject }
                .compactMap { find($0, depth: depth + 1) }.first
        }
        if let view = object as? UIView {
            return view.subviews.lazy.compactMap { find($0, depth: depth + 1) }.first
        }
        return nil
    }
    return find(root, depth: 0)?.accessibilityActivate() ?? false
}
