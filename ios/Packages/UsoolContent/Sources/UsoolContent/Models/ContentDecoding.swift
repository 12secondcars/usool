import Foundation

// MARK: - Unknown block types

/// A block whose `type` this app version doesn't know.
public struct UnknownBlock: Hashable, Sendable {
    public let type: String
    public let id: String?
    /// Where it sits, for example `lessons[12].blocks[3]`.
    public let path: String

    public init(type: String, id: String?, path: String) {
        self.type = type
        self.id = id
        self.path = path
    }
}

/// What a lesson does with a block of an unknown type.
///
/// Debug builds and every test use `.fail`, so a pack the models can't fully read stops the build. Release builds
/// use `.skip` through `ContentDecodingOptions.standard(reportUnknownBlock:)`: the block is left out and handed to
/// the reporter, which the app wires to a Sentry breadcrumb. A block is never dropped without a report, and with
/// no options at all decoding fails.
public enum UnknownBlockPolicy: Sendable {
    case fail
    case skip(report: @Sendable (UnknownBlock) -> Void)

    public var isFail: Bool {
        if case .fail = self { return true }
        return false
    }
}

public struct ContentDecodingOptions: Sendable {
    public var unknownBlocks: UnknownBlockPolicy

    public init(unknownBlocks: UnknownBlockPolicy = .fail) {
        self.unknownBlocks = unknownBlocks
    }

    /// `.fail` in debug builds; `.skip` with `reportUnknownBlock` in release builds.
    public static func standard(
        reportUnknownBlock: @escaping @Sendable (UnknownBlock) -> Void
    ) -> ContentDecodingOptions {
        #if DEBUG
        ContentDecodingOptions(unknownBlocks: .fail)
        #else
        ContentDecodingOptions(unknownBlocks: .skip(report: reportUnknownBlock))
        #endif
    }
}

public enum ContentDecodingError: Error, Equatable, Sendable, CustomStringConvertible {
    case unknownBlockType(UnknownBlock)

    public var description: String {
        switch self {
        case let .unknownBlockType(block):
            "\(block.path): unknown block type \"\(block.type)\"" + (block.id.map { " (id \($0))" } ?? "")
        }
    }
}

// MARK: - Coders

/// The JSON coders for content packs and manifests.
public enum ContentJSON {
    public static func decoder(options: ContentDecodingOptions = ContentDecodingOptions()) -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.userInfo[.contentDecodingOptions] = options
        return decoder
    }

    /// Writes the same JSON the content tools write: absent optionals are left out, keys sorted.
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// `path: problem` for a decoding failure. Holds keys, ids and numbers only, never content text,
    /// so it is safe for logs and crash reports.
    public static func describe(_ error: any Error) -> String {
        switch error {
        case let error as ContentDecodingError:
            return error.description
        case let DecodingError.dataCorrupted(context):
            return located(context.codingPath, context.debugDescription)
        case let DecodingError.keyNotFound(key, context):
            return located(context.codingPath, "missing key \"\(key.stringValue)\"")
        case let DecodingError.typeMismatch(type, context):
            return located(context.codingPath, "expected \(type)")
        case let DecodingError.valueNotFound(type, context):
            return located(context.codingPath, "expected \(type), found null")
        default:
            return String(describing: error)
        }
    }

    /// `lessons[3].blocks[2]` from a coding path.
    static func path(_ codingPath: [any CodingKey]) -> String {
        codingPath.reduce(into: "") { text, key in
            if let index = key.intValue {
                text += "[\(index)]"
            } else {
                text += text.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
    }

    private static func located(_ codingPath: [any CodingKey], _ message: String) -> String {
        let location = path(codingPath)
        return location.isEmpty ? message : "\(location): \(message)"
    }
}

extension CodingUserInfoKey {
    static let contentDecodingOptions: CodingUserInfoKey = {
        guard let key = CodingUserInfoKey(rawValue: "app.usool.content.decodingOptions") else {
            preconditionFailure("CodingUserInfoKey rejected a constant key")
        }
        return key
    }()
}

extension Decoder {
    var contentOptions: ContentDecodingOptions {
        userInfo[.contentDecodingOptions] as? ContentDecodingOptions ?? ContentDecodingOptions()
    }

    /// A keyed container that rejects any key the schema doesn't define (`additionalProperties: false`),
    /// so a field added on one side of the contract fails CT-13 instead of being ignored.
    func strictContainer<Key: CodingKey & CaseIterable>(
        keyedBy type: Key.Type
    ) throws -> KeyedDecodingContainer<Key> {
        let known = Set(Key.allCases.map(\.stringValue))
        let present = try container(keyedBy: AnyCodingKey.self).allKeys.map(\.stringValue)
        if let unknown = present.filter({ !known.contains($0) }).sorted().first {
            throw invalid("unknown key \"\(unknown)\"")
        }
        return try container(keyedBy: type)
    }

    /// A model-level rule failed (the Pydantic `model_validator`s).
    func invalid(_ message: String) -> DecodingError {
        DecodingError.dataCorrupted(.init(codingPath: codingPath, debugDescription: message))
    }
}

struct AnyCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init(_ string: String) {
        stringValue = string
        intValue = nil
    }

    init?(stringValue: String) {
        self.init(stringValue)
    }

    init(index: Int) {
        stringValue = String(index)
        intValue = index
    }

    init?(intValue: Int) {
        self.init(index: intValue)
    }
}

// MARK: - Field rules from content-schema.json

extension KeyedDecodingContainer {
    /// `minLength: 1`.
    func nonEmpty(_ key: Key) throws -> String {
        let value = try decode(String.self, forKey: key)
        if value.isEmpty {
            throw failure(key, "must not be empty")
        }
        return value
    }

    /// `pattern`.
    func matching(_ pattern: ContentPattern, _ key: Key) throws -> String {
        let value = try decode(String.self, forKey: key)
        try check(value, pattern, key)
        return value
    }

    func matchingIfPresent(_ pattern: ContentPattern, _ key: Key) throws -> String? {
        guard let value = try decodeIfPresent(String.self, forKey: key) else { return nil }
        try check(value, pattern, key)
        return value
    }

    /// `minimum` and optional `maximum`.
    func integer(_ key: Key, min: Int, max: Int? = nil) throws -> Int {
        let value = try decode(Int.self, forKey: key)
        if let max, !(min...max).contains(value) {
            throw failure(key, "\(value) is outside \(min)...\(max)")
        }
        if value < min {
            throw failure(key, "\(value) is below the minimum \(min)")
        }
        return value
    }

    /// An array with `minItems`.
    func list<T: Decodable>(_ type: T.Type, _ key: Key, minCount: Int = 0) throws -> [T] {
        let values = try decode([T].self, forKey: key)
        if values.count < minCount {
            let noun = minCount == 1 ? "item" : "items"
            throw failure(key, "needs at least \(minCount) \(noun)")
        }
        return values
    }

    /// An array of `minLength: 1` strings with `minItems`.
    func nonEmptyStrings(_ key: Key, minCount: Int = 0) throws -> [String] {
        let values = try list(String.self, key, minCount: minCount)
        try checkNonEmpty(values, key)
        return values
    }

    func nonEmptyStringsIfPresent(_ key: Key) throws -> [String]? {
        guard let values = try decodeIfPresent([String].self, forKey: key) else { return nil }
        try checkNonEmpty(values, key)
        return values
    }

    private func checkNonEmpty(_ values: [String], _ key: Key) throws {
        if let index = values.firstIndex(where: \.isEmpty) {
            let path = codingPath + [key, AnyCodingKey(index: index)]
            throw DecodingError.dataCorrupted(.init(codingPath: path, debugDescription: "must not be empty"))
        }
    }

    private func check(_ value: String, _ pattern: ContentPattern, _ key: Key) throws {
        if !pattern.matches(value) {
            throw failure(key, "does not match \(pattern.rawValue)")
        }
    }

    private func failure(_ key: Key, _ message: String) -> DecodingError {
        DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: message)
    }
}
