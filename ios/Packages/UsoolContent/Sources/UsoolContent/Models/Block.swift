import Foundation

/// The block types a lesson can hold (PRD §5.1, 09 §2.1), keyed by the JSON `type`.
public enum BlockType: String, ContentEnum {
    case heading, paragraph, list, phrase, quran, quote, steps, checklist, table, schoolDiff, callout
    case imams, nisab, zakatCalculator, recipients, link, terms

    /// The payload type that decodes this block.
    public var contentType: any BlockContent.Type {
        switch self {
        case .heading: HeadingBlock.self
        case .paragraph: ParagraphBlock.self
        case .list: ListBlock.self
        case .phrase: PhraseBlock.self
        case .quran: QuranBlock.self
        case .quote: QuoteBlock.self
        case .steps: StepsBlock.self
        case .checklist: ChecklistBlock.self
        case .table: TableBlock.self
        case .schoolDiff: SchoolDiffBlock.self
        case .callout: CalloutBlock.self
        case .imams: ImamsBlock.self
        case .nisab: NisabBlock.self
        case .zakatCalculator: ZakatCalculatorBlock.self
        case .recipients: RecipientsBlock.self
        case .link: LinkBlock.self
        case .terms: TermsBlock.self
        }
    }
}

/// The payload of one block. Each payload writes its own `type`, so a `LinkBlock` outside a lesson
/// (Heart, Schools compared) round-trips too.
public protocol BlockContent: Codable, Hashable, Sendable {
    static var blockType: BlockType { get }
    var id: String { get }
    /// This payload as a `Block`.
    var block: Block { get }
}

/// One block of a lesson, decoded from `{"type": …}`.
///
/// A type this app version doesn't know throws `ContentDecodingError.unknownBlockType`. Inside a lesson,
/// `ContentDecodingOptions.unknownBlocks` decides whether that stops decoding (debug builds, tests) or leaves the
/// block out with a report (release builds); see `UnknownBlockPolicy`.
public enum Block: Hashable, Sendable {
    case heading(HeadingBlock)
    case paragraph(ParagraphBlock)
    case list(ListBlock)
    case phrase(PhraseBlock)
    case quran(QuranBlock)
    case quote(QuoteBlock)
    case steps(StepsBlock)
    case checklist(ChecklistBlock)
    case table(TableBlock)
    case schoolDiff(SchoolDiffBlock)
    case callout(CalloutBlock)
    case imams(ImamsBlock)
    case nisab(NisabBlock)
    case zakatCalculator(ZakatCalculatorBlock)
    case recipients(RecipientsBlock)
    case link(LinkBlock)
    case terms(TermsBlock)

    public var content: any BlockContent {
        switch self {
        case let .heading(payload): payload
        case let .paragraph(payload): payload
        case let .list(payload): payload
        case let .phrase(payload): payload
        case let .quran(payload): payload
        case let .quote(payload): payload
        case let .steps(payload): payload
        case let .checklist(payload): payload
        case let .table(payload): payload
        case let .schoolDiff(payload): payload
        case let .callout(payload): payload
        case let .imams(payload): payload
        case let .nisab(payload): payload
        case let .zakatCalculator(payload): payload
        case let .recipients(payload): payload
        case let .link(payload): payload
        case let .terms(payload): payload
        }
    }

    public var type: BlockType { Swift.type(of: content).blockType }
    public var id: String { content.id }
}

extension Block: Codable {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.container(keyedBy: AnyCodingKey.self)
        let raw = try keys.decode(String.self, forKey: AnyCodingKey("type"))
        guard let type = BlockType(rawValue: raw) else {
            let id = try? keys.decodeIfPresent(String.self, forKey: AnyCodingKey("id"))
            throw ContentDecodingError.unknownBlockType(
                UnknownBlock(type: raw, id: id, path: ContentJSON.path(decoder.codingPath))
            )
        }
        self = try type.contentType.init(from: decoder).block
    }

    public func encode(to encoder: any Encoder) throws {
        try content.encode(to: encoder)
    }
}

/// One entry of a lesson's `blocks`: the block, or nothing when the policy skipped an unknown type.
struct BlockSlot: Decodable {
    let block: Block?

    init(from decoder: any Decoder) throws {
        do {
            block = try Block(from: decoder)
        } catch let ContentDecodingError.unknownBlockType(unknown) {
            switch decoder.contentOptions.unknownBlocks {
            case .fail:
                throw ContentDecodingError.unknownBlockType(unknown)
            case let .skip(report):
                report(unknown)
                block = nil
            }
        }
    }
}

extension Decoder {
    /// A strict container for a block payload whose `type`, when present, must be its own.
    func blockContainer<Key: CodingKey & CaseIterable>(
        _ blockType: BlockType,
        keyedBy keys: Key.Type
    ) throws -> KeyedDecodingContainer<Key> {
        let container = try strictContainer(keyedBy: keys)
        if let key = Key(stringValue: "type"), let raw = try container.decodeIfPresent(String.self, forKey: key),
           raw != blockType.rawValue {
            throw invalid("type \"\(raw)\" is not \"\(blockType.rawValue)\"")
        }
        return container
    }
}

extension Encoder {
    /// A keyed container with the block's `type` already written.
    func blockContainer<Key: CodingKey>(
        _ blockType: BlockType,
        keyedBy keys: Key.Type
    ) throws -> KeyedEncodingContainer<Key> {
        var container = self.container(keyedBy: keys)
        if let key = Key(stringValue: "type") {
            try container.encode(blockType, forKey: key)
        }
        return container
    }
}
