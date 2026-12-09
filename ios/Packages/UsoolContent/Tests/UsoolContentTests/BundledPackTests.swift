import Foundation
import Testing
@testable import UsoolContent

/// CT-13 (QA §4.2): the Swift `Codable` models decode the real bundled pack and manifest.
/// Every count comes from the pack itself; nothing here names a lesson's text.
struct BundledPackTests {
    private func load() throws -> (pack: ContentPack, raw: [String: Any]) {
        let data = try RepoFiles.data(RepoFiles.bundledPack)
        return (try decodeStrictly(ContentPack.self, from: data), try RawJSON.object(data))
    }

    @Test("CT-13 the bundled pack decodes, with unknown block types failing loudly")
    func bundledPackDecodes() throws {
        let (pack, raw) = try load()

        #expect(pack.version == raw["version"] as? String)
        #expect(pack.schemaVersion == raw["schemaVersion"] as? String)
        #expect(pack.stages.count == raw.array("stages").count)
        #expect(pack.lessons.count == raw.array("lessons").count)
        #expect(pack.words.count == raw.array("words").count)
        #expect(pack.names.count == raw.array("names").count)
        #expect(pack.checkIns.count == raw.array("checkIns").count)
        #expect(pack.imams.count == raw.array("imams").count)
        #expect(pack.tour.profiles.count == raw.object("tour").array("profiles").count)
        #expect(pack.tour.stops.count == raw.object("tour").array("stops").count)
        #expect(pack.schoolsCompared.parts.count == raw.object("schoolsCompared").array("parts").count)
        #expect(!pack.lessons.isEmpty)
    }

    @Test("CT-13 every block in the pack decodes, in order, and none is dropped")
    func everyBlockDecodes() throws {
        let (pack, raw) = try load()
        let rawLessons = raw.objects("lessons")
        try #require(pack.lessons.count == rawLessons.count)

        for (lesson, rawLesson) in zip(pack.lessons, rawLessons) {
            let rawBlocks = rawLesson.objects("blocks")
            #expect(lesson.id == rawLesson["id"] as? String)
            #expect(lesson.blocks.map(\.id) == rawBlocks.compactMap { $0["id"] as? String }, "lesson \(lesson.id)")
            #expect(
                lesson.blocks.map(\.type.rawValue) == rawBlocks.compactMap { $0["type"] as? String },
                "lesson \(lesson.id)"
            )
        }
    }

    @Test("CT-13 every block type the pack uses is one the models know")
    func blockTypesAreKnown() throws {
        let (pack, raw) = try load()
        let rawTypes = Set(raw.objects("lessons").flatMap { $0.objects("blocks") }.compactMap { $0["type"] as? String })
        let decodedTypes = Set(pack.lessons.flatMap(\.blocks).map(\.type.rawValue))
        #expect(rawTypes == decodedTypes)
        #expect(rawTypes.isSubset(of: Set(BlockType.allCases.map(\.rawValue))))
    }

    @Test("CT-13 the bundled manifest decodes and describes the bundled pack")
    func manifestMatchesPack() throws {
        let (pack, _) = try load()
        let manifest = try decodeStrictly(Manifest.self, from: RepoFiles.data(RepoFiles.bundledManifest))

        #expect(manifest.lessonCount == pack.lessons.count)
        #expect(manifest.version == pack.version)
        #expect(manifest.schemaVersion == pack.schemaVersion)
        #expect(manifest.schemaVersion == ContentSchema.version)
        #expect(manifest.sha256.count == 64)
    }

    @Test("CT-13 lessons sit in the stage their id names, and check-ins point at lessons in the pack")
    func referencesHold() throws {
        let (pack, _) = try load()
        let stages = Dictionary(uniqueKeysWithValues: pack.stages.map { ($0.id, $0) })
        let lessonIds = Set(pack.lessons.map(\.id))

        for lesson in pack.lessons {
            let stage = try #require(stages[lesson.stageId], "lesson \(lesson.id) names stage \(lesson.stageId)")
            #expect(stage.lessonIds.contains(lesson.id), "lesson \(lesson.id) is listed in stage \(stage.id)")
            #expect(lesson.review.lessonId == lesson.id)
        }
        for checkIn in pack.checkIns {
            #expect(lessonIds.contains(checkIn.lessonId), "check-in \(checkIn.id)")
        }
        #expect(lessonIds.count == pack.lessons.count, "lesson ids are unique")
    }

    @Test("CT-13 encoding the decoded pack gives back the same JSON (the mirror loses nothing)")
    func packRoundTrips() throws {
        let data = try RepoFiles.data(RepoFiles.bundledPack)
        let pack = try decodeStrictly(ContentPack.self, from: data)
        let encoded = try ContentJSON.encoder().encode(pack)

        let original = try JSONSerialization.jsonObject(with: data) as? NSDictionary
        let roundTripped = try JSONSerialization.jsonObject(with: encoded) as? NSDictionary
        #expect(original != nil)
        #expect(original == roundTripped)
        #expect(try decodeStrictly(ContentPack.self, from: encoded) == pack)
    }
}
