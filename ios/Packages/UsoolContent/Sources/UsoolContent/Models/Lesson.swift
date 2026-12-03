import Foundation

/// One lesson as the pack holds it: the lesson file plus its ReviewRecord and content version.
public struct Lesson: Codable, Hashable, Sendable, Identifiable {
    /// At most 48 characters (Unicode scalars, as Python's `len`).
    public static let titleMaxLength = 48
    public static let keyPointCount = 3...5

    /// `<stage>.<order>`, for example `3.5`.
    public let id: String
    public let stageId: String
    public let order: Int
    public let slug: String
    public let title: String
    public let pathTitle: String?
    public let minutes: Int
    public let essential: Bool
    public let template: Template
    public let intro: String?
    /// Block ids are unique within the lesson.
    public let blocks: [Block]
    public let keyPoints: [String]?
    public let wordIds: [String]?
    /// The chips under "Words from this lesson"; their word ids are `wordIds`, in order.
    public let wordChips: [WordChip]?
    public let reflect: String?
    public let checkInId: String?
    public let next: NextLink?
    public let followsSchool: FollowsSchool
    public let review: ReviewRecord
    public let contentVersion: String

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id, stageId, order, slug, title, pathTitle, minutes, essential, template, intro, blocks, keyPoints
        case wordIds, wordChips, reflect, checkInId, next, followsSchool, review, contentVersion
    }
}

extension Lesson {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        id = try keys.matching(.lessonId, .id)
        stageId = try keys.matching(.stageId, .stageId)
        order = try keys.integer(.order, min: 1)
        slug = try keys.matching(.slug, .slug)
        title = try keys.nonEmpty(.title)
        let titleLength = title.unicodeScalars.count
        if titleLength > Self.titleMaxLength {
            throw DecodingError.dataCorruptedError(
                forKey: .title, in: keys,
                debugDescription: "title is \(titleLength) characters; at most \(Self.titleMaxLength)"
            )
        }
        pathTitle = try keys.decodeIfPresent(String.self, forKey: .pathTitle)
        minutes = try keys.integer(.minutes, min: 1)
        essential = try keys.decode(Bool.self, forKey: .essential)
        template = try keys.decode(Template.self, forKey: .template)
        intro = try keys.decodeIfPresent(String.self, forKey: .intro)
        blocks = try keys.decode([BlockSlot].self, forKey: .blocks).compactMap(\.block)
        keyPoints = try keys.nonEmptyStringsIfPresent(.keyPoints)
        if let count = keyPoints?.count, !Self.keyPointCount.contains(count) {
            let range = Self.keyPointCount
            throw DecodingError.dataCorruptedError(
                forKey: .keyPoints, in: keys,
                debugDescription: "key points: \(count) items; expected \(range.lowerBound) to \(range.upperBound)"
            )
        }
        wordIds = try keys.nonEmptyStringsIfPresent(.wordIds)
        wordChips = try keys.decodeIfPresent([WordChip].self, forKey: .wordChips)
        reflect = try keys.decodeIfPresent(String.self, forKey: .reflect)
        checkInId = try keys.decodeIfPresent(String.self, forKey: .checkInId)
        next = try keys.decodeIfPresent(NextLink.self, forKey: .next)
        followsSchool = try keys.decode(FollowsSchool.self, forKey: .followsSchool)
        review = try keys.decode(ReviewRecord.self, forKey: .review)
        contentVersion = try keys.nonEmpty(.contentVersion)
        try checkIds(decoder)
    }

    /// The Pydantic `LessonFields._ids` rules.
    private func checkIds(_ decoder: any Decoder) throws {
        let parts = id.split(separator: ".").map(String.init)
        if parts.first != stageId {
            throw decoder.invalid("lesson \(id) is not in stage \(stageId)")
        }
        if parts.count == 2, Int(parts[1]) != order {
            throw decoder.invalid("lesson \(id) has order \(order)")
        }
        let blockIds = blocks.map(\.id)
        if Set(blockIds).count != blockIds.count {
            throw decoder.invalid("block ids must be unique within a lesson")
        }
        if let wordChips, wordChips.compactMap(\.wordId) != (wordIds ?? []) {
            throw decoder.invalid("wordChips must list the same words as wordIds, in order")
        }
    }
}

/// "Next" at the end of a lesson or check-in. A nil `lessonId` means back to the path.
public struct NextLink: Codable, Hashable, Sendable {
    public let lessonId: String?
    public let label: String

    enum CodingKeys: String, CodingKey, CaseIterable { case lessonId, label }
}

extension NextLink {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        lessonId = try keys.matchingIfPresent(.lessonId, .lessonId)
        label = try keys.nonEmpty(.label)
    }
}

/// A chip under "Words from this lesson".
public struct WordChip: Codable, Hashable, Sendable {
    /// Nil when the chip's word has no Words entry yet. The schema requires the key, but the pack leaves out
    /// nulls, so a missing key decodes as nil and nil is written as a missing key.
    public let wordId: String?
    public let label: String

    enum CodingKeys: String, CodingKey, CaseIterable { case wordId, label }
}

extension WordChip {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        wordId = try keys.decodeIfPresent(String.self, forKey: .wordId)
        label = try keys.nonEmpty(.label)
    }
}

/// The review state of one lesson (09 §6). Josh's approval is recorded in `content/reviews/`, never by the app.
public struct ReviewRecord: Codable, Hashable, Sendable {
    public let lessonId: String
    /// `sha256:<64 hex>` of the lesson file.
    public let contentHash: String
    public let status: ReviewStatus
    public let sources: [String]
    /// Empty while pending; set when approved.
    public let reviewedBy: [String]
    public let reviewedAt: String?
    public let sourceCheckedBy: String?
    public let schoolsCovered: [SchoolId]?
    public let notes: String?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case lessonId, contentHash, status, sources, reviewedBy, reviewedAt, sourceCheckedBy, schoolsCovered, notes
    }
}

extension ReviewRecord {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        lessonId = try keys.matching(.lessonId, .lessonId)
        contentHash = try keys.matching(.contentHash, .contentHash)
        status = try keys.decode(ReviewStatus.self, forKey: .status)
        sources = try keys.decode([String].self, forKey: .sources)
        reviewedBy = try keys.decode([String].self, forKey: .reviewedBy)
        reviewedAt = try keys.decodeIfPresent(String.self, forKey: .reviewedAt)
        sourceCheckedBy = try keys.decodeIfPresent(String.self, forKey: .sourceCheckedBy)
        schoolsCovered = try keys.decodeIfPresent([SchoolId].self, forKey: .schoolsCovered)
        notes = try keys.decodeIfPresent(String.self, forKey: .notes)

        switch status {
        case .approved where reviewedBy.isEmpty || (reviewedAt ?? "").isEmpty:
            throw decoder.invalid("an approved ReviewRecord needs reviewedBy and reviewedAt")
        case .pending where !reviewedBy.isEmpty:
            throw decoder.invalid("a pending ReviewRecord has no reviewers yet")
        default:
            break
        }
    }
}

extension Lesson: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Lesson" }
extension NextLink: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "NextLink" }
extension WordChip: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "WordChip" }
extension ReviewRecord: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "ReviewRecord" }
