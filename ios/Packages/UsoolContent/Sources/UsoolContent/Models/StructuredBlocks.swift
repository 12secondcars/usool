import Foundation

// Blocks with structure (steps, tables, the four schools, links) and the widget blocks the renderer fills
// from live data.

public struct StepsBlock: BlockContent {
    public static let blockType = BlockType.steps
    public let id: String
    /// Numbered consecutively.
    public let steps: [Step]
    public let title: String?

    public var block: Block { .steps(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, steps, title }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        steps = try keys.list(Step.self, .steps, minCount: 1)
        title = try keys.decodeIfPresent(String.self, forKey: .title)

        let numbers = steps.map(\.number)
        if let first = numbers.first, numbers != Array(first..<(first + numbers.count)) {
            throw decoder.invalid("steps must be numbered consecutively, got \(numbers)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(steps, forKey: .steps)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

public struct ChecklistBlock: BlockContent {
    public static let blockType = BlockType.checklist
    public let id: String
    public let title: String
    public let items: [String]

    public var block: Block { .checklist(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, title, items }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        title = try keys.nonEmpty(.title)
        items = try keys.nonEmptyStrings(.items, minCount: 1)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(title, forKey: .title)
        try keys.encode(items, forKey: .items)
    }
}

/// Every row has one cell per column.
public struct TableBlock: BlockContent {
    public static let blockType = BlockType.table
    public let id: String
    public let columns: [String]
    public let rows: [[String]]
    public let note: String?
    public let title: String?

    public var block: Block { .table(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, columns, rows, note, title }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        columns = try keys.list(String.self, .columns, minCount: 1)
        rows = try keys.list([String].self, .rows, minCount: 1)
        note = try keys.decodeIfPresent(String.self, forKey: .note)
        title = try keys.decodeIfPresent(String.self, forKey: .title)

        if let index = rows.firstIndex(where: { $0.count != columns.count }) {
            throw decoder.invalid("table row \(index + 1) has \(rows[index].count) cells, expected \(columns.count)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(columns, forKey: .columns)
        try keys.encode(rows, forKey: .rows)
        try keys.encodeIfPresent(note, forKey: .note)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

/// Where the four schools differ on one topic: at most four rows, each naming the schools it speaks for.
public struct SchoolDiffBlock: BlockContent {
    public static let blockType = BlockType.schoolDiff
    public static let maxRows = 4
    public let id: String
    public let topic: String
    public let rows: [SchoolDiffRow]
    public let title: String?

    public var block: Block { .schoolDiff(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, topic, rows, title }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        topic = try keys.nonEmpty(.topic)
        rows = try keys.list(SchoolDiffRow.self, .rows, minCount: 1)
        title = try keys.decodeIfPresent(String.self, forKey: .title)

        if rows.count > Self.maxRows {
            throw decoder.invalid("schoolDiff has \(rows.count) rows; at most \(Self.maxRows)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(topic, forKey: .topic)
        try keys.encode(rows, forKey: .rows)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

public struct RecipientsBlock: BlockContent {
    public static let blockType = BlockType.recipients
    public let id: String
    public let items: [String]
    public let title: String?

    public var block: Block { .recipients(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id, items, title }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        items = try keys.nonEmptyStrings(.items, minCount: 1)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(items, forKey: .items)
        try keys.encodeIfPresent(title, forKey: .title)
    }
}

/// A link to another screen. Also used outside lessons (Heart, Schools compared).
public struct LinkBlock: BlockContent {
    public static let blockType = BlockType.link
    public let id: String
    public let label: String
    /// A route name or lesson id (JSON `to`).
    public let destination: String

    public var block: Block { .link(self) }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case type, id, label
        case destination = "to"
    }

    public init(from decoder: any Decoder) throws {
        let keys = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        label = try keys.nonEmpty(.label)
        destination = try keys.nonEmpty(.destination)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
        try keys.encode(label, forKey: .label)
        try keys.encode(destination, forKey: .destination)
    }
}

/// The four imams card.
public struct ImamsBlock: BlockContent {
    public static let blockType = BlockType.imams
    public let id: String

    public var block: Block { .imams(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id }

    public init(from decoder: any Decoder) throws {
        id = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self).nonEmpty(.id)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
    }
}

/// Today's nisab, from `GET /nisab`.
public struct NisabBlock: BlockContent {
    public static let blockType = BlockType.nisab
    public let id: String

    public var block: Block { .nisab(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id }

    public init(from decoder: any Decoder) throws {
        id = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self).nonEmpty(.id)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
    }
}

public struct ZakatCalculatorBlock: BlockContent {
    public static let blockType = BlockType.zakatCalculator
    public let id: String

    public var block: Block { .zakatCalculator(self) }

    enum CodingKeys: String, CodingKey, CaseIterable { case type, id }

    public init(from decoder: any Decoder) throws {
        id = try decoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self).nonEmpty(.id)
    }

    public func encode(to encoder: any Encoder) throws {
        var keys = try encoder.blockContainer(Self.blockType, keyedBy: CodingKeys.self)
        try keys.encode(id, forKey: .id)
    }
}

extension StepsBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Steps" }
extension ChecklistBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Checklist" }
extension TableBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Table" }
extension SchoolDiffBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "SchoolDiff" }
extension RecipientsBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Recipients" }
extension LinkBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Link" }
extension ImamsBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Imams" }
extension NisabBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Nisab" }
extension ZakatCalculatorBlock: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "ZakatCalculator" }
