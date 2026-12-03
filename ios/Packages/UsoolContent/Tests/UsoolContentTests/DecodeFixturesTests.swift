import Foundation
import Testing
@testable import UsoolContent

/// G0-11: the G0-10 schema fixtures behave the same in Swift as in Pydantic
/// (`tools/build_content/tests/test_schema.py`): every valid fixture decodes and every invalid one fails
/// with a clear message. The JSON here mirrors `valid-blocks.yaml` and the test's invalid cases structurally,
/// with neutral placeholder text, because Foundation reads no YAML and religious text stays out of Swift.
struct DecodeFixturesTests {
    static func validBlocks() throws -> [JSONFixture] {
        guard let blocks = try Fixtures.json("valid-blocks") as? [[String: Any]] else { throw JSONFixture.BadFixture() }
        return try blocks.map { block in
            let type = block["type"] as? String ?? "?"
            return try JSONFixture(name: "\(type)-\(block["id"] as? String ?? "?")", kind: type, json: block)
        }
    }

    static func invalidBlocks() throws -> [JSONFixture] {
        try JSONFixture.list(Fixtures.json("invalid-blocks"))
    }

    static func lessonFile() throws -> [String: Any] {
        guard let file = try Fixtures.json("invalid-lessons") as? [String: Any] else { throw JSONFixture.BadFixture() }
        return file
    }

    /// The base lesson with each case's `set` merged in and `unset` keys removed (like `lesson(**overrides)`).
    static func invalidLessons() throws -> [JSONFixture] {
        let file = try lessonFile()
        let base = file.object("base")
        return try file.objects("cases").map { entry in
            var lesson = base
            for (key, value) in entry["set"] as? [String: Any] ?? [:] {
                lesson[key] = value
            }
            for key in entry["unset"] as? [String] ?? [] {
                lesson[key] = nil
            }
            return try JSONFixture(
                name: entry["name"] as? String ?? "?",
                json: lesson,
                message: entry["message"] as? String ?? ""
            )
        }
    }

    static func records(_ group: String) throws -> [JSONFixture] {
        guard let file = try Fixtures.json("records") as? [String: Any] else { throw JSONFixture.BadFixture() }
        return try JSONFixture.list(file[group] ?? [])
    }

    /// The model each record fixture's `kind` names (`Never` always throws, so a typo fails the test).
    static func recordType(_ kind: String) -> any Decodable.Type {
        switch kind {
        case "review": ReviewRecord.self
        case "stage": Stage.self
        case "wordChip": WordChip.self
        case "manifest": Manifest.self
        case "word": Word.self
        case "question": Question.self
        case "divineName": DivineName.self
        case "tourProfile": TourProfile.self
        default: Never.self
        }
    }

    @Test("Every block type has a valid fixture")
    func everyBlockTypeHasAFixture() throws {
        let types = Set(try Self.validBlocks().map(\.kind))
        #expect(types == Set(BlockType.allCases.map(\.rawValue)))
    }

    @Test("Valid block fixtures decode", arguments: try validBlocks())
    func validBlockDecodes(_ fixture: JSONFixture) throws {
        let block = try decodeStrictly(Block.self, from: fixture.data)
        #expect(block.type.rawValue == fixture.kind)
        #expect(try decodeStrictly(Block.self, from: ContentJSON.encoder().encode(block)) == block)
    }

    @Test("Invalid block fixtures fail to decode with a clear message", arguments: try invalidBlocks())
    func invalidBlockFails(_ fixture: JSONFixture) {
        expectDecodingFails(Block.self, fixture)
    }

    @Test("The base lesson for the invalid cases decodes, so each case fails for its own reason")
    func baseLessonDecodes() throws {
        let base = try JSONSerialization.data(withJSONObject: Self.lessonFile().object("base"))
        let lesson = try decodeStrictly(Lesson.self, from: base)
        #expect(lesson.blocks.isEmpty)
        #expect(lesson.review.status == .pending)
    }

    @Test("Invalid lesson fixtures fail to decode with a clear message", arguments: try invalidLessons())
    func invalidLessonFails(_ fixture: JSONFixture) {
        expectDecodingFails(Lesson.self, fixture)
    }

    @Test("Valid record fixtures decode", arguments: try records("valid"))
    func validRecordDecodes(_ fixture: JSONFixture) throws {
        _ = try decodeStrictly(Self.recordType(fixture.kind), from: fixture.data)
    }

    @Test("Invalid record fixtures fail to decode with a clear message", arguments: try records("invalid"))
    func invalidRecordFails(_ fixture: JSONFixture) {
        expectDecodingFails(Self.recordType(fixture.kind), fixture)
    }

    @Test("A stage whose dimension is null and one that leaves it out decode the same")
    func nullAndMissingDimensionAgree() throws {
        let stages = try Self.records("valid").filter { $0.kind == "stage" }
        let decoded = try stages.map { try decodeStrictly(Stage.self, from: $0.data) }
        #expect(decoded.allSatisfy { $0.dimension == nil })
    }
}
