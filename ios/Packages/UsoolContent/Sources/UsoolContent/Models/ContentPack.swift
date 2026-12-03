import Foundation

/// The whole content pack (`content-pack.json`), built by `make content` (ARCHITECTURE §5.4).
/// Counts are whatever the pack holds; never assume them.
public struct ContentPack: Codable, Hashable, Sendable {
    public let version: String
    public let schemaVersion: String
    public let stages: [Stage]
    public let lessons: [Lesson]
    public let words: [Word]
    public let names: [DivineName]
    public let checkIns: [CheckIn]
    public let tour: TourFile
    public let heart: HeartFile
    public let schoolsCompared: SchoolsComparedFile
    public let imams: [Imam]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case version, schemaVersion, stages, lessons, words, names, checkIns, tour, heart, schoolsCompared, imams
    }
}

extension ContentPack {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        version = try keys.nonEmpty(.version)
        schemaVersion = try keys.nonEmpty(.schemaVersion)
        stages = try keys.decode([Stage].self, forKey: .stages)
        lessons = try keys.decode([Lesson].self, forKey: .lessons)
        words = try keys.decode([Word].self, forKey: .words)
        names = try keys.decode([DivineName].self, forKey: .names)
        checkIns = try keys.decode([CheckIn].self, forKey: .checkIns)
        tour = try keys.decode(TourFile.self, forKey: .tour)
        heart = try keys.decode(HeartFile.self, forKey: .heart)
        schoolsCompared = try keys.decode(SchoolsComparedFile.self, forKey: .schoolsCompared)
        imams = try keys.decode([Imam].self, forKey: .imams)
    }
}

/// `manifest.json`: what the pack is and which app versions may use it (the correction-pack rule).
public struct Manifest: Codable, Hashable, Sendable {
    public let version: String
    /// Lowercase hex SHA-256 of the pack's bytes.
    public let sha256: String
    public let schemaVersion: String
    public let lessonCount: Int
    public let minAppVersion: String

    enum CodingKeys: String, CodingKey, CaseIterable { case version, sha256, schemaVersion, lessonCount, minAppVersion }
}

extension Manifest {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        version = try keys.nonEmpty(.version)
        sha256 = try keys.matching(.sha256, .sha256)
        schemaVersion = try keys.nonEmpty(.schemaVersion)
        lessonCount = try keys.integer(.lessonCount, min: 0)
        minAppVersion = try keys.nonEmpty(.minAppVersion)
    }
}

/// One of the seven stages, with its lessons in path order.
public struct Stage: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let num: Int
    public let dimLabel: String
    public let title: String
    /// The stage label used in lesson kickers.
    public let kicker: String
    public let about: String
    /// Nil where the stage has no Islam, Iman or Ihsan mapping. Required by the schema but left out of the pack
    /// when null, so a missing key decodes as nil.
    public let dimension: Dimension?
    /// `<id>.1`, `<id>.2`, … in order. May name lessons the pack doesn't hold yet.
    public let lessonIds: [String]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id, num, dimLabel, title, kicker, about, dimension, lessonIds
    }
}

extension Stage {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        id = try keys.matching(.stageId, .id)
        num = try keys.integer(.num, min: 1, max: 7)
        dimLabel = try keys.nonEmpty(.dimLabel)
        title = try keys.nonEmpty(.title)
        kicker = try keys.nonEmpty(.kicker)
        about = try keys.nonEmpty(.about)
        dimension = try keys.decodeIfPresent(Dimension.self, forKey: .dimension)
        lessonIds = try keys.list(String.self, .lessonIds, minCount: 1)

        if String(num) != id {
            throw decoder.invalid("stage \(id) has num \(num)")
        }
        for (index, lessonId) in lessonIds.enumerated() where lessonId != "\(id).\(index + 1)" {
            throw decoder.invalid("stage \(id): lesson \(index + 1) is \(lessonId), expected \(id).\(index + 1)")
        }
    }
}

/// A word in Words (58 in the MVP, counted by CT-2 from the content, not here).
public struct Word: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let translit: String
    public let english: String
    public let arabic: String
    public let definition: String
    public let set: Dimension

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id, translit, definition, set
        case english = "en"
        case arabic = "ar"
    }
}

extension Word {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        id = try keys.matching(.wordId, .id)
        translit = try keys.nonEmpty(.translit)
        english = try keys.nonEmpty(.english)
        arabic = try keys.nonEmpty(.arabic)
        definition = try keys.nonEmpty(.definition)
        set = try keys.decode(Dimension.self, forKey: .set)
    }
}

/// One of the Names, from the reviewed source (`NamesFile.source`).
public struct DivineName: Codable, Hashable, Sendable {
    /// 1 to 99 (JSON `n`).
    public let number: Int
    public let translit: String
    public let arabic: String
    public let english: String
    public let meaning: String

    enum CodingKeys: String, CodingKey, CaseIterable {
        case translit, meaning
        case number = "n"
        case arabic = "ar"
        case english = "en"
    }
}

extension DivineName {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        number = try keys.integer(.number, min: 1, max: 99)
        translit = try keys.nonEmpty(.translit)
        arabic = try keys.nonEmpty(.arabic)
        english = try keys.nonEmpty(.english)
        meaning = try keys.nonEmpty(.meaning)
    }
}

/// The check-in at the end of a lesson.
public struct CheckIn: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let lessonId: String
    public let questions: [Question]
    public let passMessage: String
    public let next: NextLink?

    enum CodingKeys: String, CodingKey, CaseIterable { case id, lessonId, questions, passMessage, next }
}

extension CheckIn {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        id = try keys.nonEmpty(.id)
        lessonId = try keys.matching(.lessonId, .lessonId)
        questions = try keys.list(Question.self, .questions, minCount: 1)
        passMessage = try keys.nonEmpty(.passMessage)
        next = try keys.decodeIfPresent(NextLink.self, forKey: .next)
    }
}

public struct Question: Codable, Hashable, Sendable {
    public let topic: String
    public let prompt: String
    public let options: [String]
    /// Index into `options` (CT-10 checks the range).
    public let answer: Int
    public let why: String

    enum CodingKeys: String, CodingKey, CaseIterable { case topic, prompt, options, answer, why }
}

extension Question {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        topic = try keys.nonEmpty(.topic)
        prompt = try keys.nonEmpty(.prompt)
        options = try keys.nonEmptyStrings(.options, minCount: 2)
        answer = try keys.integer(.answer, min: 0)
        why = try keys.decode(String.self, forKey: .why)
    }
}

/// One of the four imams (the `imams` block and Schools compared).
public struct Imam: Codable, Hashable, Sendable {
    public let school: SchoolId
    public let schoolName: String
    public let arabic: String
    public let name: String
    public let dates: String
    public let text: String

    enum CodingKeys: String, CodingKey, CaseIterable {
        case school, schoolName, name, dates, text
        case arabic = "ar"
    }
}

extension Imam {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        school = try keys.decode(SchoolId.self, forKey: .school)
        schoolName = try keys.nonEmpty(.schoolName)
        arabic = try keys.nonEmpty(.arabic)
        name = try keys.nonEmpty(.name)
        dates = try keys.nonEmpty(.dates)
        text = try keys.nonEmpty(.text)
    }
}

extension ContentPack: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "ContentPack" }
extension Manifest: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Manifest" }
extension Stage: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Stage" }
extension Word: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Word" }
extension DivineName: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "DivineName" }
extension CheckIn: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "CheckIn" }
extension Question: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Question" }
extension Imam: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Imam" }
