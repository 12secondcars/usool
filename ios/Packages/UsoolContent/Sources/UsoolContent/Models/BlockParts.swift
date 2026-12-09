import Foundation

/// Arabic with transliteration and English. Used inside steps; `PhraseBlock` is the block form.
public struct Phrase: Codable, Hashable, Sendable {
    public let arabic: String
    /// May hold line breaks.
    public let translit: String
    public let english: String
    public let source: String?
    public let apiRef: String?
    public let title: String?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case translit, source, apiRef, title
        case arabic = "ar"
        case english = "en"
    }
}

extension Phrase {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        arabic = try keys.nonEmpty(.arabic)
        translit = try keys.decode(String.self, forKey: .translit)
        english = try keys.decode(String.self, forKey: .english)
        source = try keys.decodeIfPresent(String.self, forKey: .source)
        apiRef = try keys.decodeIfPresent(String.self, forKey: .apiRef)
        title = try keys.decodeIfPresent(String.self, forKey: .title)
    }
}

/// One step of a guide (wudu, prayer).
public struct Step: Codable, Hashable, Sendable {
    /// 1 or more; consecutive within a `StepsBlock` (JSON `n`).
    public let number: Int
    public let title: String
    public let count: String?
    public let tag: StepTag?
    public let body: String
    public let posture: Posture?
    public let phrase: Phrase?
    public let note: String?
    /// For example "Step 1 of 12 · Standing".
    public let label: String?
    /// Phrases after the first.
    public let phrases: [Phrase]?
    /// Notes after the first.
    public let notes: [String]?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case title, count, tag, body, posture, phrase, note, label, phrases, notes
        case number = "n"
    }
}

extension Step {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        number = try keys.integer(.number, min: 1)
        title = try keys.nonEmpty(.title)
        count = try keys.decodeIfPresent(String.self, forKey: .count)
        tag = try keys.decodeIfPresent(StepTag.self, forKey: .tag)
        body = try keys.decode(String.self, forKey: .body)
        posture = try keys.decodeIfPresent(Posture.self, forKey: .posture)
        phrase = try keys.decodeIfPresent(Phrase.self, forKey: .phrase)
        note = try keys.decodeIfPresent(String.self, forKey: .note)
        label = try keys.decodeIfPresent(String.self, forKey: .label)
        phrases = try keys.decodeIfPresent([Phrase].self, forKey: .phrases)
        notes = try keys.decodeIfPresent([String].self, forKey: .notes)
    }
}

/// One position in a `SchoolDiffBlock` or a Schools compared issue, and the schools that hold it.
public struct SchoolDiffRow: Codable, Hashable, Sendable {
    public let schools: [SchoolId]
    public let text: String

    enum CodingKeys: String, CodingKey, CaseIterable { case schools, text }
}

extension SchoolDiffRow {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        schools = try keys.list(SchoolId.self, .schools, minCount: 1)
        text = try keys.nonEmpty(.text)
    }
}

/// One entry of a `TermsBlock`.
public struct Term: Codable, Hashable, Sendable {
    public let term: String
    public let arabic: String?
    public let gloss: String?
    public let text: String?

    enum CodingKeys: String, CodingKey, CaseIterable {
        case term, gloss, text
        case arabic = "ar"
    }
}

extension Term {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        term = try keys.nonEmpty(.term)
        arabic = try keys.decodeIfPresent(String.self, forKey: .arabic)
        gloss = try keys.decodeIfPresent(String.self, forKey: .gloss)
        text = try keys.decodeIfPresent(String.self, forKey: .text)
    }
}

extension Phrase: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Phrase" }
extension Step: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Step" }
extension SchoolDiffRow: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "SchoolDiffRow" }
extension Term: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "Term" }
