import SwiftUI
@testable import UsoolUI

/// Reads what a view actually applies (accessibility labels, traits, hiding, grouping; buttons and their roles
/// and disabled state; appear actions; transitions) by walking the view value with `Mirror`, evaluating
/// the `body` of every view that is not a SwiftUI primitive. A test that uses it fails when the modifier it checks
/// is deleted from the view, which a test of a constant beside the view cannot do.
///
/// SwiftUI keeps no public tree of a view in a unit test (the accessibility tree is only built while an assistive
/// technology runs), so this reads the view's value. It is a reader of what the code applies, not a replacement
/// for the VoiceOver pass (H-37). `ViewProbeTests` holds positive controls for every kind of finding it reports:
/// a "not applied" assertion is only worth anything because the reader is proven to see the modifier when it is.
@MainActor
struct ViewProbe {
    /// One accessibility attachment (`.accessibilityLabel`, `.accessibilityAddTraits`, `.accessibilityHidden`,
    /// `.accessibilityElement`) and what sits under it.
    struct Attachment {
        var label: String?
        /// Names of the traits set on this attachment (only the ones the probe knows).
        var traits: Set<String> = []
        var isHidden: Bool?
        var behavior: String?
        var texts: [String] = []
        var containsImage = false
        /// Names of the view types found beneath this attachment (for example a `ProgressView`).
        var containedTypes: Set<String> = []
        var isDisabled = false
        /// What `.accessibilityValue` sets (the first text of each), and `.accessibilityHint`.
        var values: [String] = []
        var hints: [String] = []
        /// An ancestor hides this attachment's view from VoiceOver (`isHidden` is about this attachment itself).
        var isHiddenByAncestor = false
    }

    /// A piece of text and whether VoiceOver can reach it (neither it nor an ancestor hides it).
    struct TextLeaf: Equatable {
        let string: String
        let isHiddenFromVoiceOver: Bool
    }

    struct ProbedButton {
        var texts: [String]
        var role: ButtonRole?
        var isDisabled: Bool
    }

    private(set) var attachments: [Attachment] = []
    private(set) var buttons: [ProbedButton] = []
    private(set) var texts: [String] = []
    /// The same texts, in order, with whether VoiceOver can reach each.
    private(set) var textLeaves: [TextLeaf] = []
    /// How many `.disabled(...)` modifiers the view attaches, whatever their value (a view that must stay tappable
    /// attaches none).
    private(set) var disabledModifierCount = 0
    private(set) var appearActions: [@MainActor () -> Void] = []
    private(set) var transitions: [String] = []
    /// The actions of `.onChange(of:)` on a `String`, called as `(old, new)`.
    private(set) var stringChangeActions: [(String, String) -> Void] = []
    private(set) var typeNames: Set<String> = []
    /// How many instances of each type were found (`typeNames` only says which types were).
    private(set) var typeCounts: [String: Int] = [:]

    /// The number of instances of every type whose name ends with `suffix` (for example `"UsoolUI.TextArea"`).
    func instanceCount(ofTypeEndingWith suffix: String) -> Int {
        typeCounts.filter { $0.key.hasSuffix(suffix) }.values.reduce(0, +)
    }
    /// `String(describing:)` of every modifier applied (for example `_AllowsHitTestingModifier(allowsHitTesting:
    /// false)`), for tests that read a modifier's setting rather than its presence.
    private(set) var modifierDescriptions: [String] = []
    /// What each `.redacted(reason:)` in the view adds to an empty set of redaction reasons.
    private(set) var appliedRedactions: [RedactionReasons] = []
    private(set) var imageCount = 0
    /// The text of every `ArabicText` in the view, in tree order (its `Text` keeps the string in attributes).
    private(set) var arabicTexts: [String] = []

    init(_ view: some View) {
        var walker = Walker()
        walker.walk(view, Context())
        self = walker.result
    }

    // Queries

    /// The attachments that carry `trait` and have `text` somewhere beneath them.
    func attachments(with trait: String, containing text: String) -> [Attachment] {
        attachments.filter { $0.traits.contains(trait) && $0.texts.contains(text) }
    }

    func hasHeader(containing text: String) -> Bool { !attachments(with: "header", containing: text).isEmpty }

    func button(titled title: String) -> ProbedButton? { buttons.first { $0.texts.contains(title) } }

    /// True when every image in the probed view sits under an attachment that hides it from VoiceOver.
    var everyImageIsHidden: Bool {
        imageCount > 0 && imageCount == attachments.filter { $0.isHidden == true && $0.containsImage }.count
    }

    // Walking

    private struct Context {
        var attachmentIndices: [Int] = []
        var isDisabled = false
        var isHidden = false
        var depth = 0
    }

    @MainActor
    private struct Walker {
        var result = ViewProbe.empty
        var visited = 0

        mutating func walk(_ value: Any, _ context: Context) {
            visited += 1
            guard context.depth < 80, visited < 200_000 else { return }
            var context = context
            context.depth += 1
            let name = String(reflecting: type(of: value))
            record(typeNamed: name, context)
            if let arabic = value as? ArabicText, !arabic.isHidden { result.arabicTexts.append(arabic.plainText) }
            if recordLeaf(value, context) { return }
            if name.hasPrefix("SwiftUI.Button<") {
                walkButton(value, context)
                return
            }
            if name.hasPrefix("SwiftUI.ModifiedContent<") {
                walkModified(value, context)
                return
            }
            if let view = value as? any View, !name.hasPrefix("SwiftUI."), let body = ViewProbe.body(of: view) {
                walk(body, context)
                return
            }
            for child in Mirror(reflecting: value).children {
                if ViewProbe.isStateStorage(child.value) { continue }
                walk(child.value, context)
            }
        }

        private mutating func record(typeNamed name: String, _ context: Context) {
            result.typeNames.insert(name)
            result.typeCounts[name, default: 0] += 1
            for index in context.attachmentIndices { result.attachments[index].containedTypes.insert(name) }
        }

        /// Texts and images end the walk; returns true when `value` was one.
        private mutating func recordLeaf(_ value: Any, _ context: Context) -> Bool {
            if let text = value as? Text {
                let string = ViewProbe.firstString(in: text) ?? ""
                result.texts.append(string)
                result.textLeaves.append(TextLeaf(string: string, isHiddenFromVoiceOver: context.isHidden))
                for index in context.attachmentIndices { result.attachments[index].texts.append(string) }
                return true
            }
            if value is Image {
                result.imageCount += 1
                for index in context.attachmentIndices { result.attachments[index].containsImage = true }
                return true
            }
            return false
        }

        private mutating func walkButton(_ value: Any, _ context: Context) {
            let mirror = Mirror(reflecting: value)
            let role = mirror.children.first { $0.label == "role" }?.value
            let before = result.texts.count
            if let label = mirror.children.first(where: { $0.label == "label" })?.value { walk(label, context) }
            result.buttons.append(
                ProbedButton(
                    texts: Array(result.texts[before...]), role: ViewProbe.unwrap(role) as? ButtonRole,
                    isDisabled: context.isDisabled
                )
            )
        }

        private mutating func walkModified(_ value: Any, _ context: Context) {
            var context = context
            let mirror = Mirror(reflecting: value)
            let content = mirror.children.first { $0.label == "content" }?.value
            let modifier = mirror.children.first { $0.label == "modifier" }?.value
            if let modifier {
                let modifierName = String(reflecting: type(of: modifier))
                result.typeNames.insert(modifierName)
                result.modifierDescriptions.append(String(describing: modifier))
                applyAccessibility(modifier, named: modifierName, context: &context)
                applyEnvironment(modifier, named: modifierName, context: &context)
                applyActions(modifier, named: modifierName)
            }
            if let content { walk(content, context) }
        }

        private mutating func applyAccessibility(_ modifier: Any, named name: String, context: inout Context) {
            if name == "SwiftUI.AccessibilityAttachmentModifier" {
                var attachment = ViewProbe.readAttachment(modifier)
                attachment.isDisabled = context.isDisabled
                attachment.isHiddenByAncestor = context.isHidden
                result.attachments.append(attachment)
                context.attachmentIndices.append(result.attachments.count - 1)
                if attachment.isHidden == true { context.isHidden = true }
            } else if name == "SwiftUI.AccessibilityContainerModifier" {
                var attachment = Attachment()
                attachment.behavior = ViewProbe.typeTrail(of: modifier)
                attachment.isDisabled = context.isDisabled
                result.attachments.append(attachment)
                context.attachmentIndices.append(result.attachments.count - 1)
            }
        }

        private mutating func applyEnvironment(_ modifier: Any, named name: String, context: inout Context) {
            let transform = Mirror(reflecting: modifier).children.first { $0.label == "transform" }?.value
            if name.hasPrefix("SwiftUI._EnvironmentKeyTransformModifier<Swift.Bool>") {
                // Only `isEnabled` means "disabled": `.scrollDisabled(true)` and others write Bool keys too.
                let keyPath = Mirror(reflecting: modifier).children.first { $0.label == "keyPath" }?.value
                guard let keyPath = keyPath as? WritableKeyPath<EnvironmentValues, Bool>,
                    keyPath == \EnvironmentValues.isEnabled,
                    let transform = transform as? (inout Bool) -> Void
                else { return }
                result.disabledModifierCount += 1
                var enabled = true
                transform(&enabled)
                if !enabled { context.isDisabled = true }
            } else if name.hasPrefix("SwiftUI._EnvironmentKeyTransformModifier<SwiftUI.RedactionReasons>") {
                guard let transform = transform as? (inout RedactionReasons) -> Void else { return }
                var reasons: RedactionReasons = []
                transform(&reasons)
                result.appliedRedactions.append(reasons)
            }
        }

        private mutating func applyActions(_ modifier: Any, named name: String) {
            if name.hasPrefix("SwiftUI._AppearanceActionModifier") {
                let appear = Mirror(reflecting: modifier).children.first { $0.label == "appear" }?.value
                if let closure = ViewProbe.closure(ViewProbe.unwrap(appear)) { result.appearActions.append(closure) }
            } else if name.hasPrefix("SwiftUI._ValueActionModifier2<Swift.String>") {
                let action = Mirror(reflecting: modifier).children.first { $0.label == "action" }?.value
                if let action = action as? (String, String) -> Void { result.stringChangeActions.append(action) }
            } else if name.hasPrefix("SwiftUI._TraitWritingModifier<SwiftUI.TransitionTraitKey") {
                result.transitions.append(ViewProbe.typeTrail(of: modifier))
            }
        }
    }

    private static var empty: ViewProbe { ViewProbe(empty: ()) }
    private init(empty: Void) {}
}

// Reading SwiftUI's own storage
extension ViewProbe {
    private static func body<V: View>(of view: V) -> Any? {
        V.Body.self == Never.self ? nil : view.body
    }

    private static func isStateStorage(_ value: Any) -> Bool {
        let name = String(reflecting: type(of: value))
        return ["SwiftUI.Binding<", "SwiftUI.State<", "SwiftUI.FocusState<", "SwiftUI.Environment<",
                "SwiftUI.ScaledMetric<", "SwiftUI.AppStorage<", "SwiftUI.StateObject<", "SwiftUI.ObservedObject<",
                "SwiftUI.FocusedValue<", "SwiftUI.GestureState<",
        ].contains { name.hasPrefix($0) }
    }

    /// SwiftUI stores action closures as main-actor closures; older shapes are tried as well.
    static func closure(_ value: Any?) -> (@MainActor () -> Void)? {
        guard let value else { return nil }
        if let main = value as? @MainActor () -> Void { return main }
        if let plain = value as? () -> Void { return { plain() } }
        return nil
    }

    static func unwrap(_ value: Any?) -> Any? {
        guard let value else { return nil }
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .optional else { return value }
        return mirror.children.first.flatMap { unwrap($0.value) }
    }

    static func firstString(in value: Any, depth: Int = 0) -> String? {
        guard depth < 8 else { return nil }
        if let string = value as? String { return string }
        for child in Mirror(reflecting: value).children where child.label != "bundle" && child.label != "table" {
            if let found = firstString(in: child.value, depth: depth + 1) { return found }
        }
        return nil
    }

    /// The type names along a value's reflection, enough to tell one transition from another.
    static func typeTrail(of value: Any, depth: Int = 0) -> String {
        guard depth < 6 else { return "" }
        let own = String(describing: type(of: value))
        let inner = Mirror(reflecting: value).children.map { typeTrail(of: $0.value, depth: depth + 1) }
        return ([own] + inner).joined(separator: ">")
    }

    private static func readAttachment(_ modifier: Any) -> Attachment {
        var attachment = Attachment()
        let storage = find("storage", in: modifier)
        let value = storage.flatMap { find("value", in: $0) }
        let properties = value.flatMap { find("properties", in: $0) }
        if let properties {
            if let label = unwrap(find("label", in: properties)) {
                attachment.label = labelTexts(in: label).first
            }
            if let traits = unwrap(find("traits", in: properties)) {
                attachment.traits = traitNames(in: traits)
            }
            if let visibility = unwrap(find("visibility", in: properties)) {
                let set = find("value", in: visibility).map { rawBits($0) } ?? 0
                let mask = find("mask", in: visibility).map { rawBits($0) } ?? 0
                attachment.isHidden = set & mask != 0
            }
        }
        if let behavior = unwrap(find("behavior", in: modifier)) {
            attachment.behavior = String(describing: behavior)
        }
        collectValuesAndHints(modifier, into: &attachment)
        return attachment
    }

    /// `.accessibilityValue` and `.accessibilityHint` live under SwiftUI's own storage types, found by name.
    private static func collectValuesAndHints(_ node: Any, into attachment: inout Attachment, depth: Int = 0) {
        guard depth < 12 else { return }
        let name = String(describing: type(of: node))
        if name == "AccessibilityValueStorage" { attachment.values += labelTexts(in: node); return }
        if name.hasPrefix("AccessibilityPropertiesEntry<Array<Text>>") {
            attachment.hints += labelTexts(in: node)
            return
        }
        for child in Mirror(reflecting: node).children {
            collectValuesAndHints(child.value, into: &attachment, depth: depth + 1)
        }
    }

    /// Every value of `type` in the view's tree, custom views entered through their `body` (modifiers and their
    /// settings included, so a `KeyboardShortcut` or a `StrokeStyle` can be read). `intoBodies` false stops at the
    /// first custom view's body, so only the view's own modifiers show.
    static func values<T>(of type: T.Type, in view: Any, intoBodies: Bool = true) -> [T] {
        var found: [T] = []
        collect(view, intoBodies: intoBodies, depth: 0, into: &found)
        return found
    }

    private static func collect<T>(_ value: Any, intoBodies: Bool, depth: Int, into found: inout [T]) {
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

    private static func bodyOfAny(_ view: some View) -> Any? { body(of: view) }

    private static func find(_ label: String, in value: Any) -> Any? {
        Mirror(reflecting: value).children.first { $0.label == label }?.value
    }

    private static func labelTexts(in value: Any, depth: Int = 0) -> [String] {
        guard depth < 6 else { return [] }
        if let text = value as? Text { return [firstString(in: text) ?? ""] }
        return Mirror(reflecting: value).children.flatMap { labelTexts(in: $0.value, depth: depth + 1) }
    }

    private static func rawBits(_ value: Any, depth: Int = 0) -> UInt {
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

    private static let knownTraits: [(String, AccessibilityTraits)] = [
        ("header", .isHeader), ("button", .isButton), ("selected", .isSelected), ("staticText", .isStaticText),
        ("link", .isLink), ("image", .isImage), ("updatesFrequently", .updatesFrequently),
        ("summaryElement", .isSummaryElement), ("modal", .isModal),
    ]

    private static func traitNames(in traits: Any) -> Set<String> {
        let setValue = find("value", in: traits).map { rawBits($0) } ?? 0
        let mask = find("mask", in: traits).map { rawBits($0) } ?? 0
        let effective = setValue & mask
        var names = Set<String>()
        for (name, trait) in knownTraits {
            let bits = rawBits(trait)
            if bits != 0, effective & bits == bits { names.insert(name) }
        }
        return names
    }
}
