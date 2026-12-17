import SwiftUI
import UsoolDesign
@testable import UsoolUI

/// What a view hands to `ArabicText` and what `ArabicText` draws, read from the view value (not restated from
/// constants).
@MainActor
enum ArabicReading {
    /// The string and style each `ArabicText` in `view` was given, in order.
    static func given(in view: Any) -> [(text: String, style: UsoolFont.ArabicStyle?)] {
        ViewReflection.values(of: ArabicText.self, in: view).map { arabic in
            let children = Mirror(reflecting: arabic).children
            return (
                children.first { $0.label == "text" }?.value as? String ?? "",
                children.first { $0.label == "style" }?.value as? UsoolFont.ArabicStyle
            )
        }
    }

    /// The attributed strings the `ArabicText` views of `view` draw.
    static func drawn(in view: Any) -> [AttributedString] {
        ViewReflection.values(of: ArabicText.self, in: view).flatMap { arabic in
            ViewReflection.values(of: Text.self, in: arabic).compactMap { attributed(in: $0, depth: 0) }
        }
    }

    private static func attributed(in node: Any, depth: Int) -> AttributedString? {
        guard depth < 12 else { return nil }
        if let found = node as? AttributedString { return found }
        for child in Mirror(reflecting: node).children {
            if let found = attributed(in: child.value, depth: depth + 1) { return found }
        }
        return nil
    }

    static func scalars(_ text: String) -> [Unicode.Scalar] { Array(text.unicodeScalars) }
}
