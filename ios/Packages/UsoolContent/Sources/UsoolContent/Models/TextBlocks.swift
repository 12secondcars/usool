import Foundation

// Blocks that carry text. Swift names that differ from the JSON key are mapped in `CodingKeys`
// (`arabic` is `ar`, `english` is `en`).

public struct HeadingBlock: BlockContent {
    public static let blockType = BlockType.heading
    public let id: String
    /// 1 to 3.
    public let level: Int
    public let text: String
    /// Small label above the heading.
    public let kicker: String?

    public var block: Block { .heading(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, level, text, kicker }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        level = try keys.integer(.level, min: 1, max: 3)
        text = try keys.nonEmpty(.text)
        kicker = try keys.decodeIfPresent(String.self, forKey: .kicker)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(level, forKey: .level)
        try keys.encode(text, forKey: .text)
        try keys.encodeIfPresent(kicker, forKey: .kicker)
    }
}

/// Inline `**bold**` and `*italic*` only (09 §2.1).
public struct ParagraphBlock: BlockContent {
    public static let blockType = BlockType.paragraph
    public let id: String
    public let text: String

    public var block: Block { .paragraph(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, text }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        text = try keys.nonEmpty(.text)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(text, forKey: .text)
    }
}

public struct ListBlock: BlockContent {
    public static let blockType = BlockType.list
    public let id: String
    public let style: ListStyle
    public let items: [String]
    public let title: String?

    public var block: Block { .list(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, style, items, title }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        style = try keys.decode(ListStyle.self, forKey: .style)
        items = try keys.nonEmptyStrings(.items, minCount: 1)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(style, forKey: .style)
        try keys.encode(items, forKey: .items)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

/// Arabic with transliteration and English, from the reviewed content.
public struct PhraseBlock: BlockContent {
    public static let blockType = BlockType.phrase
    public let id: String
    public let arabic: String
    public let translit: String
    public let english: String
    public let source: String?
    public let apiRef: String?
    public let title: String?

    public var block: Block { .phrase(self) }

    /// The same phrase without its block id.
    public var phrase: Phrase {
        Phrase(arabic: arabic, translit: translit, english: english, source: source, apiRef: apiRef, title: title)
    }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case type, id, translit, source, apiRef, title
        case arabic = "ar"
        case english = "en"
    }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        arabic = try keys.nonEmpty(.arabic)
        translit = try keys.decode(String.self, forKey: .translit)
        english = try keys.decode(String.self, forKey: .english)
        source = try keys.decodeIfPresent(String.self, forKey: .source)
        apiRef = try keys.decodeIfPresent(String.self, forKey: .apiRef)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(arabic, forKey: .arabic)
        try keys.encode(translit, forKey: .translit)
        try keys.encode(english, forKey: .english)
        try keys.encodeIfPresent(source, forKey: .source)
        try keys.encodeIfPresent(apiRef, forKey: .apiRef)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

/// A verse. `arabic` is the pinned Uthmani text, checked byte for byte by CT-4.
public struct QuranBlock: BlockContent {
    public static let blockType = BlockType.quran
    public let id: String
    public let ref: String
    public let arabic: String
    public let translit: String?
    public let english: String
    public let title: String?
    public let subtitle: String?
    public let intro: String?

    public var block: Block { .quran(self) }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case type, id, ref, translit, title, subtitle, intro
        case arabic = "ar"
        case english = "en"
    }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        ref = try keys.nonEmpty(.ref)
        arabic = try keys.nonEmpty(.arabic)
        translit = try keys.decodeIfPresent(String.self, forKey: .translit)
        english = try keys.decode(String.self, forKey: .english)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
        subtitle = try keys.decodeIfPresent(String.self, forKey: .subtitle)
        intro = try keys.decodeIfPresent(String.self, forKey: .intro)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(ref, forKey: .ref)
        try keys.encode(arabic, forKey: .arabic)
        try keys.encodeIfPresent(translit, forKey: .translit)
        try keys.encode(english, forKey: .english)
        try keys.encodeIfPresent(title, forKey: .title)
        try keys.encodeIfPresent(subtitle, forKey: .subtitle)
        try keys.encodeIfPresent(intro, forKey: .intro)
    }
}

public struct QuoteBlock: BlockContent {
    public static let blockType = BlockType.quote
    public let id: String
    public let text: String
    public let ref: String

    public var block: Block { .quote(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, text, ref }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        text = try keys.nonEmpty(.text)
        ref = try keys.decode(String.self, forKey: .ref)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(text, forKey: .text)
        try keys.encode(ref, forKey: .ref)
    }
}

public struct CalloutBlock: BlockContent {
    public static let blockType = BlockType.callout
    public let id: String
    public let tone: CalloutTone
    public let text: String
    public let title: String?

    public var block: Block { .callout(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, tone, text, title }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        tone = try keys.decode(CalloutTone.self, forKey: .tone)
        text = try keys.nonEmpty(.text)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(tone, forKey: .tone)
        try keys.encode(text, forKey: .text)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

/// Labelled cards and definition lists.
public struct TermsBlock: BlockContent {
    public static let blockType = BlockType.terms
    public let id: String
    public let items: [Term]
    public let title: String?
    /// `false` when the file leaves it out.
    public let numbered: Bool

    public var block: Block { .terms(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, items, title, numbered }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        items = try keys.list(Term.self, .items, minCount: 1)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
        numbered = try keys.decodeIfPresent(Bool.self, forKey: .numbered) ?? false
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(items, forKey: .items)
        try keys.encodeIfPresent(title, forKey: .title)
        try keys.encode(numbered, forKey: .numbered)
    }
}

extension HeadingBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Heading" }
extension ParagraphBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Paragraph" }
extension ListBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "ListBlock" }
extension PhraseBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "PhraseBlock" }
extension QuranBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Quran" }
extension QuoteBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Quote" }
extension CalloutBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Callout" }
extension TermsBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Terms" }
