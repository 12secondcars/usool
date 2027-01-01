import Foundation

/// The Swift mirror of `content/content-schema.json` (exported from `tools/build_content/schema.py`).
///
/// The models mirror everything a content pack or manifest can contain. JSON names, required fields and the
/// structural rules are the schema's; the Pydantic model validators (title length, key point count, lesson id
/// and stage, unique block ids, step numbering, table shape, review completeness) are repeated in each type's
/// `init(from:)`. Keys the schema doesn't define are rejected, as Pydantic's `extra="forbid"` does.
/// CT-13 (`UsoolContentTests`) checks this mirror against the schema file and the bundled pack.
public enum ContentSchema {
    /// The `schemaVersion` these models read. A pack or manifest with another version needs new models.
    public static let version = "1.0.0"

    /// Every model with a `$defs` entry, for the CT-13 contract test.
    static let mirrors: [any SchemaMirror.Type] = [
        ContentPack.self, Manifest.self,
        Stage.self, Lesson.self, NextLink.self, WordChip.self, ReviewRecord.self,
        HeadingBlock.self, ParagraphBlock.self, ListBlock.self, PhraseBlock.self, QuranBlock.self, QuoteBlock.self,
        StepsBlock.self, ChecklistBlock.self, TableBlock.self, SchoolDiffBlock.self, CalloutBlock.self,
        ImamsBlock.self, NisabBlock.self, ZakatCalculatorBlock.self, RecipientsBlock.self, LinkBlock.self,
        TermsBlock.self,
        Phrase.self, Step.self, SchoolDiffRow.self, Term.self,
        Word.self, DivineName.self, CheckIn.self, Question.self, Imam.self,
        TourFile.self, TourProfile.self, TourStart.self, TourStop.self,
        HeartFile.self, HeartSection.self, HeartItem.self, HeartState.self,
        SchoolsComparedFile.self, ComparePart.self, CompareGroup.self, CompareIssue.self,
    ]
}

/// A type that mirrors one `$defs` entry of the content schema.
protocol SchemaMirror: Decodable, Sendable {
    associatedtype Keys: CodingKey & CaseIterable
    /// The `$defs` name.
    static var schemaName: String { get }
}

extension SchemaMirror {
    /// The JSON property names this type reads and writes.
    static var schemaKeys: Set<String> { Set(Keys.allCases.map(\.stringValue)) }
}

// MARK: - Enums

/// A closed set of string values from the schema. Decoding an unknown value fails with the allowed list.
public protocol ContentEnum: RawRepresentable, CaseIterable, Codable, Hashable, Sendable
where RawValue == String {}

extension ContentEnum {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let value = Self(rawValue: raw) else {
            let allowed = Self.allCases.map(\.rawValue).joined(separator: ", ")
            let message = "\"\(raw)\" is not one of \(allowed)"
            throw DecodingError.dataCorruptedError(in: container, debugDescription: message)
        }
        self = value
    }
}

public enum SchoolId: String, ContentEnum {
    case hanafi, maliki, shafii, hanbali
}

/// The school a lesson's rulings follow, or `all` when the lesson states no school-specific ruling.
public enum FollowsSchool: String, ContentEnum {
    case hanafi, maliki, shafii, hanbali, all
}

/// Where someone is starting from (Welcome, the tour's three profiles).
public enum StartPoint: String, ContentEnum {
    case new, months, refresh
}

public enum Dimension: String, ContentEnum {
    case islam, iman, ihsan
}

/// The renderer template for a lesson (ARCHITECTURE §6.1).
public enum Template: String, ContentEnum {
    case article, guide, prayerSteps, prayerReference, prayerTimes, zakat, schools
}

public enum ListStyle: String, ContentEnum {
    case bullet, check, numbered
}

public enum CalloutTone: String, ContentEnum {
    case note, aid
}

public enum StepTag: String, ContentEnum {
    case essential, recommended
}

public enum Posture: String, ContentEnum {
    case standing, bowing, prostration, sitting
}

public enum ReviewStatus: String, ContentEnum {
    case pending, approved
}

// MARK: - Patterns

/// The schema's string patterns. The raw value is the pattern exactly as `content-schema.json` writes it
/// (CT-13 compares them); `matches` implements it on UTF-8 bytes, so it needs no `Regex` at launch.
public enum ContentPattern: String, CaseIterable, Sendable {
    case lessonId = #"^[1-7]\.[0-9]{1,2}$"#
    case stageId = "^[1-7]$"
    case slug = "^[a-z0-9]+(?:-[a-z0-9]+)*$"
    case wordId = "^[a-z0-9-]+$"
    case sha256 = "^[0-9a-f]{64}$"
    case contentHash = "^sha256:[0-9a-f]{64}$"

    public func matches(_ value: String) -> Bool {
        let bytes = Array(value.utf8)
        switch self {
        case .lessonId:
            return (3...4).contains(bytes.count) && Self.isStage(bytes[0]) && bytes[1] == UInt8(ascii: ".")
                && bytes[2...].allSatisfy(Self.isDigit)
        case .stageId:
            return bytes.count == 1 && Self.isStage(bytes[0])
        case .slug:
            let parts = bytes.split(separator: UInt8(ascii: "-"), omittingEmptySubsequences: false)
            return !bytes.isEmpty && parts.allSatisfy { !$0.isEmpty && $0.allSatisfy(Self.isLowerOrDigit) }
        case .wordId:
            return !bytes.isEmpty && bytes.allSatisfy { Self.isLowerOrDigit($0) || $0 == UInt8(ascii: "-") }
        case .sha256:
            return Self.isHex64(bytes[...])
        case .contentHash:
            let prefix = Array("sha256:".utf8)
            return bytes.starts(with: prefix) && Self.isHex64(bytes[prefix.count...])
        }
    }

    private static func isDigit(_ byte: UInt8) -> Bool { (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) }
    private static func isStage(_ byte: UInt8) -> Bool { (UInt8(ascii: "1")...UInt8(ascii: "7")).contains(byte) }
    private static func isLower(_ byte: UInt8) -> Bool { (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte) }
    private static func isLowerOrDigit(_ byte: UInt8) -> Bool { isLower(byte) || isDigit(byte) }

    private static func isHex64(_ bytes: ArraySlice<UInt8>) -> Bool {
        bytes.count == 64 && bytes.allSatisfy { isDigit($0) || (UInt8(ascii: "a")...UInt8(ascii: "f")).contains($0) }
    }
}
