import SwiftUI

/// Reads what a SwiftUI view really applies, by reflecting over the value it builds (`body`, then every modifier).
///
/// A test that reads a property the view merely also computes passes when the view forgets to apply it. This reads
/// the modifiers themselves, so deleting `.accessibilityAddTraits(...)`, `.accessibilityLabel(...)` or
/// `.accessibilityHidden(true)` from a view fails the test that expects it. Unit tests have no accessibility tree to
/// query (there is no window scene), which is why this reads the value tree instead.
///
/// It depends on SwiftUI's private type names (`AccessibilityAttachmentModifier` and friends). `ViewReflectionTests`
/// checks it against a view with known modifiers, so a change in those names fails loudly rather than silently
/// reporting "nothing applied".
@MainActor
enum ViewReflection {
    /// The accessibility modifiers of one `.accessibility...` group on a view.
    struct Attachment: Equatable {
        var labels: [String] = []
        var values: [String] = []
        var hints: [String] = []
        var traitBits: UInt64 = 0
        /// This view hides itself from VoiceOver.
        var hidesSelf = false
        /// The `.accessibilitySortPriority` this attaches (higher is read first), nil when it sets none.
        var sortPriority: Double?
        /// An ancestor hides this view from VoiceOver.
        var hiddenByAncestor = false

        var isEmpty: Bool {
            labels.isEmpty && values.isEmpty && hints.isEmpty && traitBits == 0 && !hidesSelf && sortPriority == nil
        }

        @MainActor func has(_ traits: AccessibilityTraits) -> Bool {
            let wanted = ViewReflection.bits(of: traits)
            return wanted != 0 && traitBits & wanted == wanted
        }
    }

    /// A piece of text and whether VoiceOver can reach it (no ancestor, and not itself, hides it).
    struct TextLeaf: Equatable {
        let string: String
        let hiddenFromVoiceOver: Bool
    }

    // MARK: Queries

    static func attachments(in view: Any) -> [Attachment] {
        var found: [Attachment] = []
        walk(view, hidden: false) { node, hidden in
            if let attachment = attachment(ofModifier: node, hiddenByAncestor: hidden), !attachment.isEmpty {
                found.append(attachment)
            }
        }
        return found
    }

    static func texts(in view: Any) -> [TextLeaf] {
        var found: [TextLeaf] = []
        walk(view, hidden: false) { node, hidden in
            if let text = node as? Text {
                found.append(TextLeaf(string: strings(in: text).first ?? "", hiddenFromVoiceOver: hidden))
            }
        }
        return found
    }

    /// Every value of `type` in the tree. Custom views are entered through their `body`.
    static func values<T>(of type: T.Type, in view: Any, intoBodies: Bool = true) -> [T] {
        var found: [T] = []
        walk(view, hidden: false, intoBodies: intoBodies) { node, _ in
            if let match = node as? T { found.append(match) }
        }
        return found
    }

    /// How many `.disabled(...)` modifiers the view attaches. SwiftUI stores `.disabled` as an environment transform
    /// (`_EnvironmentKeyTransformModifier<Bool>`), not as an environment write; the value inside is a closure, so
    /// this counts attachments, which is what "a view that must stay tappable attaches none" needs.
    static func disabledModifiers(in view: Any) -> Int {
        values(of: _EnvironmentKeyTransformModifier<Bool>.self, in: view).count
    }

    /// The bits SwiftUI stores for `traits`, found by reflecting a view that has them.
    static func bits(of traits: AccessibilityTraits) -> UInt64 {
        var bits: UInt64 = 0
        walk(Color.clear.accessibilityAddTraits(traits), hidden: false) { node, _ in
            bits |= traitBits(ofModifier: node)
        }
        return bits
    }

    // MARK: Walking

    /// Calls `visit` for every node, in document order, with whether an ancestor hides it from VoiceOver.
    /// `intoBodies` false stops at the first custom view's `body` boundary: only the view's own modifiers show.
    static func walk(_ value: Any, hidden: Bool, intoBodies: Bool = true, depth: Int = 0, visit: (Any, Bool) -> Void) {
        guard depth < 80 else { return }
        visit(value, hidden)
        let name = String(describing: type(of: value))
        if name.hasPrefix("ModifiedContent<") {
            let children = Dictionary(
                uniqueKeysWithValues: Mirror(reflecting: value).children.compactMap { child in
                    child.label.map { ($0, child.value) }
                }
            )
            var childHidden = hidden
            if let modifier = children["modifier"],
               attachment(ofModifier: modifier, hiddenByAncestor: false)?.hidesSelf == true {
                childHidden = true
            }
            if let modifier = children["modifier"] { visit(modifier, hidden) }
            if let content = children["content"] {
                walk(content, hidden: childHidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
            }
            return
        }
        if value is Text || value is Color || value is Image { return }
        if let view = value as? any View, !String(reflecting: type(of: view)).hasPrefix("SwiftUI.") {
            if let body = bodyOf(view) {
                if intoBodies || depth == 0 {
                    walk(body, hidden: hidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
                }
                return
            }
        }
        for child in Mirror(reflecting: value).children {
            walk(child.value, hidden: hidden, intoBodies: intoBodies, depth: depth + 1, visit: visit)
        }
    }

    private static func bodyOf<V: View>(_ view: V) -> Any? {
        V.Body.self == Never.self ? nil : view.body
    }

    // MARK: Reading SwiftUI's accessibility storage

    private static func attachment(ofModifier node: Any, hiddenByAncestor: Bool) -> Attachment? {
        guard String(describing: type(of: node)) == "AccessibilityAttachmentModifier" else { return nil }
        var attachment = Attachment(hiddenByAncestor: hiddenByAncestor)
        collect(node, into: &attachment)
        return attachment
    }

    private static func traitBits(ofModifier node: Any) -> UInt64 {
        attachment(ofModifier: node, hiddenByAncestor: false)?.traitBits ?? 0
    }

    private static func collect(_ node: Any, into attachment: inout Attachment) {
        let name = String(describing: type(of: node))
        if name == "AccessibilityLabelStorage" { attachment.labels += texts(under: node); return }
        if name == "AccessibilityValueStorage" { attachment.values += texts(under: node); return }
        if name.hasPrefix("AccessibilityPropertiesEntry<Array<Text>>") {
            attachment.hints += texts(under: node)
            return
        }
        // `.accessibilitySortPriority` is a custom property whose entry holds an optional Double.
        if name == "AccessibilityPropertiesEntry<Optional<Double>>" {
            attachment.sortPriority = doubles(under: node).first
            return
        }
        // SwiftUI stores a (value, mask) pair; the first is what is set.
        if name == "AccessibilityNullableOptionSet<AccessibilityTraitSet>" {
            if let set = Mirror(reflecting: node).children.first?.value,
               let bits = Mirror(reflecting: set).children.first?.value as? UInt64 {
                attachment.traitBits |= bits
            }
            return
        }
        if name == "AccessibilityNullableOptionSet<AccessibilityVisibility>" {
            if let set = Mirror(reflecting: node).children.first?.value,
               let bits = Mirror(reflecting: set).children.first?.value as? UInt32, bits != 0 {
                attachment.hidesSelf = true
            }
            return
        }
        for child in Mirror(reflecting: node).children { collect(child.value, into: &attachment) }
    }

    private static func doubles(under node: Any) -> [Double] {
        if let value = node as? Double { return [value] }
        return Mirror(reflecting: node).children.flatMap { doubles(under: $0.value) }
    }

    private static func texts(under node: Any) -> [String] {
        if let text = node as? Text { return strings(in: text).prefix(1).map { $0 } }
        return Mirror(reflecting: node).children.flatMap { texts(under: $0.value) }
    }

    /// The strings stored in a `Text` (its verbatim content, or a localized key).
    private static func strings(in node: Any) -> [String] {
        if let string = node as? String { return [string] }
        return Mirror(reflecting: node).children.flatMap { strings(in: $0.value) }
    }
}
