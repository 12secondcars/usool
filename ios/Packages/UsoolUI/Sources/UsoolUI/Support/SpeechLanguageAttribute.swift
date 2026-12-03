import Foundation
import UIKit

/// `AttributedString` has no built-in speech-language attribute, but UIKit's is a plain `NSAttributedString` key
/// (`accessibilitySpeechLanguage`). This declares it for `AttributedString` under the same raw name, so the run
/// carries `accessibilitySpeechLanguage = "ar"` when it is bridged for accessibility.
enum SpeechLanguageAttribute: ObjectiveCConvertibleAttributedStringKey {
    typealias Value = String
    typealias ObjectiveCValue = NSString

    static let name = NSAttributedString.Key.accessibilitySpeechLanguage.rawValue

    static func objectiveCValue(for value: String) throws -> NSString { value as NSString }
    static func value(for object: NSString) throws -> String { object as String }
}

extension AttributeScopes {
    struct UsoolAttributes: AttributeScope {
        let speechLanguage: SpeechLanguageAttribute
    }

    var usool: UsoolAttributes.Type { UsoolAttributes.self }
}

extension AttributeDynamicLookup {
    subscript<T: AttributedStringKey>(
        dynamicMember keyPath: KeyPath<AttributeScopes.UsoolAttributes, T>
    ) -> T {
        self[T.self]
    }
}
