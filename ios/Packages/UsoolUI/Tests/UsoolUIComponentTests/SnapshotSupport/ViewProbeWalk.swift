import SwiftUI
@testable import UsoolUI

// `ViewProbe`'s tree readers: the static walk, the typed value search and the readers of SwiftUI's trait storage.
// Walking the value tree directly
extension ViewProbe {
    /// The view an `.overlay` or `.background` modifier draws, when `modifier` is one: they hold a view of their own,
    /// beside the content they modify, which a walk of `content` alone would never reach.
    static func layeredContent(of modifier: Any) -> Any? {
        let name = String(reflecting: type(of: modifier))
        if name.hasPrefix("SwiftUI._OverlayModifier<") { return find("overlay", in: modifier) }
        if name.hasPrefix("SwiftUI._BackgroundModifier<") { return find("background", in: modifier) }
        return nil
    }

    /// Calls `visit` for every node of the value tree, in document order, with whether an ancestor hides it from
    /// VoiceOver. Modifiers are visited too (as the modifier value, before the hiding it applies to the view it
    /// modifies), custom views are entered through their `body`, and the content of `.overlay` and `.background` is
    /// walked after the content they modify. `intoBodies` false stops at the first custom view's `body`, so only
    /// the view's own modifiers show.
    static func walk(_ value: Any, intoBodies: Bool = true, visit: (Any, Bool) -> Void) {
        walk(value, hidden: false, intoBodies: intoBodies, depth: 0, visit: visit)
    }

    static func walk(_ value: Any, hidden: Bool, intoBodies: Bool, depth: Int, visit: (Any, Bool) -> Void) {
        guard depth < 80 else { return }
        visit(value, hidden)
        let name = String(reflecting: type(of: value))
        if name.hasPrefix("SwiftUI.ModifiedContent<") {
            let modifier = find("modifier", in: value)
            var childHidden = hidden
            if let modifier {
                visit(modifier, hidden)
                if String(reflecting: type(of: modifier)) == "SwiftUI.AccessibilityAttachmentModifier",
                    readAttachment(modifier).isHidden == true {
                    childHidden = true
                }
            }
            if let content = find("content", in: value) {
                walk(content, hidden: childHidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
            }
            if let modifier, let layered = layeredContent(of: modifier) {
                walk(layered, hidden: hidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
            }
            return
        }
        if value is Text || value is Color || value is Image { return }
        if let view = value as? any View, !name.hasPrefix("SwiftUI."), let body = bodyOfAny(view) {
            if intoBodies || depth == 0 {
                walk(body, hidden: hidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
            }
            return
        }
        for child in Mirror(reflecting: value).children where !isStateStorage(child.value) {
            walk(child.value, hidden: hidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
        }
    }
}

// Typed values and trait bits
extension ViewProbe {
    /// Every value of `type` in the view's tree, custom views entered through their `body` (modifiers and their
    /// settings included, so a `KeyboardShortcut` or a `StrokeStyle` can be read). `intoBodies` false stops at the
    /// first custom view's body, so only the view's own modifiers show.
    static func values<T>(of type: T.Type, in view: Any, intoBodies: Bool = true) -> [T] {
        var found: [T] = []
        collect(view, intoBodies: intoBodies, depth: 0, into: &found)
        return found
    }

    static func collect<T>(_ value: Any, intoBodies: Bool, depth: Int, into found: inout [T]) {
        guard depth < 80 else { return }
        // A match ends the branch: an `Optional<T>` would otherwise be counted again through its payload.
        if let match = value as? T { found.append(match); return }
        let name = String(reflecting: type(of: value))
        if value is Text || value is Color || value is Image { return }
        if let view = value as? any View, !name.hasPrefix("SwiftUI."), let body = Self.bodyOfAny(view) {
            if intoBodies || depth == 0 { collect(body, intoBodies: intoBodies, depth: depth + 1, into: &found) }
            return
        }
        for child in Mirror(reflecting: value).children where !isStateStorage(child.value) {
            collect(child.value, intoBodies: intoBodies, depth: depth + 1, into: &found)
        }
    }

    static func bodyOfAny(_ view: some View) -> Any? { body(of: view) }

    static func find(_ label: String, in value: Any) -> Any? {
        Mirror(reflecting: value).children.first { $0.label == label }?.value
    }

    static func labelTexts(in value: Any, depth: Int = 0) -> [String] {
        guard depth < 6 else { return [] }
        if let text = value as? Text { return [firstString(in: text) ?? ""] }
        return Mirror(reflecting: value).children.flatMap { labelTexts(in: $0.value, depth: depth + 1) }
    }

    static func rawBits(_ value: Any, depth: Int = 0) -> UInt {
        guard depth < 6 else { return 0 }
        for child in Mirror(reflecting: value).children {
            if child.label == "rawValue", let bits = child.value as? any BinaryInteger {
                return UInt(truncatingIfNeeded: bits)
            }
            let nested = rawBits(child.value, depth: depth + 1)
            if nested != 0 { return nested }
        }
        return 0
    }

    static let knownTraits: [(String, AccessibilityTraits)] = [
        ("header", .isHeader), ("button", .isButton), ("selected", .isSelected), ("staticText", .isStaticText),
        ("link", .isLink), ("image", .isImage), ("updatesFrequently", .updatesFrequently),
        ("summaryElement", .isSummaryElement), ("modal", .isModal),
    ]

    static func effectiveTraitBits(in traits: Any) -> UInt {
        let setValue = find("value", in: traits).map { rawBits($0) } ?? 0
        let mask = find("mask", in: traits).map { rawBits($0) } ?? 0
        return setValue & mask
    }

    static func traitNames(forBits effective: UInt) -> Set<String> {
        var names = Set<String>()
        for (name, trait) in knownTraits {
            let bits = rawBits(trait)
            if bits != 0, effective & bits == bits { names.insert(name) }
        }
        return names
    }
}
