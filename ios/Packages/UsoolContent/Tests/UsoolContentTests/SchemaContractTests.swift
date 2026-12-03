import Foundation
import Testing
@testable import UsoolContent

/// CT-13 (QA §4.2), second half: the Swift models mirror `content/content-schema.json`, so a schema change
/// on either side fails here (ARCHITECTURE §5.4).
struct SchemaContractTests {
    private let schema: [String: Any]
    private let defs: [String: [String: Any]]

    init() throws {
        schema = try RawJSON.object(RepoFiles.data(RepoFiles.contentSchema))
        defs = schema["$defs"] as? [String: [String: Any]] ?? [:]
    }

    /// Every `$defs` entry the app can meet: everything reachable from `ContentPack` and `Manifest`.
    /// The rest (`StagesFile`, `Allowlist`, `LessonFields`, …) describe source files only the Python tools read.
    private var reachable: Set<String> {
        var seen: Set<String> = []
        var queue = ["ContentPack", "Manifest"]
        while let name = queue.popLast() {
            guard seen.insert(name).inserted, let def = defs[name] else { continue }
            queue += Self.refs(in: def)
        }
        return seen
    }

    private static func refs(in node: Any) -> [String] {
        if let object = node as? [String: Any] {
            let own = (object["$ref"] as? String).map { [String($0.split(separator: "/").last ?? "")] } ?? []
            return own + object.filter { $0.key != "$ref" }.values.flatMap(refs(in:))
        }
        if let array = node as? [Any] {
            return array.flatMap(refs(in:))
        }
        return []
    }

    private func properties(_ name: String) -> [String: [String: Any]] {
        defs[name]?["properties"] as? [String: [String: Any]] ?? [:]
    }

    @Test("CT-13 the schema version is the one the models mirror")
    func schemaVersionMatches() {
        #expect(schema["schemaVersion"] as? String == ContentSchema.version)
        #expect(schema["$ref"] as? String == "#/$defs/ContentPack")
    }

    @Test("CT-13 every model the pack and manifest use has a Swift mirror with the same keys")
    func everyReachableModelIsMirrored() {
        let mirrored = Dictionary(uniqueKeysWithValues: ContentSchema.mirrors.map { ($0.schemaName, $0) })
        #expect(Set(mirrored.keys) == reachable)

        for name in reachable.sorted() {
            guard let mirror = mirrored[name] else { continue }
            #expect(mirror.schemaKeys == Set(properties(name).keys), "\(name) keys")
        }
    }

    @Test("CT-13 block types match the schema's discriminator")
    func blockTypesMatch() throws {
        let blocks = try #require(properties("Lesson")["blocks"]?["items"] as? [String: Any])
        let discriminator = try #require(blocks["discriminator"] as? [String: Any])
        let mapping = try #require(discriminator["mapping"] as? [String: String])

        #expect(discriminator["propertyName"] as? String == "type")
        #expect(Set(mapping.keys) == Set(BlockType.allCases.map(\.rawValue)))
        for type in BlockType.allCases {
            let def = mapping[type.rawValue]?.split(separator: "/").last.map(String.init)
            #expect(def == (type.contentType as? any SchemaMirror.Type)?.schemaName, "\(type.rawValue)")
            #expect(type.contentType.blockType == type)
            #expect(properties(def ?? "")["type"]?["const"] as? String == type.rawValue)
        }
    }

    /// Schema enums by `Model.property`, with the Swift enum that mirrors each.
    private static let enums: [String: [String]] = [
        "Callout.tone": CalloutTone.allCases.map(\.rawValue),
        "Imam.school": SchoolId.allCases.map(\.rawValue),
        "Lesson.followsSchool": FollowsSchool.allCases.map(\.rawValue),
        "Lesson.template": Template.allCases.map(\.rawValue),
        "ListBlock.style": ListStyle.allCases.map(\.rawValue),
        "ReviewRecord.schoolsCovered": SchoolId.allCases.map(\.rawValue),
        "ReviewRecord.status": ReviewStatus.allCases.map(\.rawValue),
        "SchoolDiffRow.schools": SchoolId.allCases.map(\.rawValue),
        "Stage.dimension": Dimension.allCases.map(\.rawValue),
        "Step.posture": Posture.allCases.map(\.rawValue),
        "Step.tag": StepTag.allCases.map(\.rawValue),
        "TourProfile.id": StartPoint.allCases.map(\.rawValue),
        "Word.set": Dimension.allCases.map(\.rawValue),
    ]

    private static func enumValues(in node: Any) -> [String]? {
        guard let object = node as? [String: Any] else { return nil }
        if let values = object["enum"] as? [String] { return values }
        for key in ["anyOf", "oneOf"] {
            for branch in object[key] as? [Any] ?? [] {
                if let values = enumValues(in: branch) { return values }
            }
        }
        return object["items"].flatMap(enumValues(in:))
    }

    @Test("CT-13 every enum in the schema has a Swift enum with the same values, in order")
    func enumsMatch() {
        var found: [String: [String]] = [:]
        for name in reachable {
            for (property, spec) in properties(name) {
                if let values = Self.enumValues(in: spec) {
                    found["\(name).\(property)"] = values
                }
            }
        }
        #expect(Set(found.keys) == Set(Self.enums.keys))
        for (path, values) in found.sorted(by: { $0.key < $1.key }) {
            #expect(Self.enums[path] == values, "\(path)")
        }
    }

    private static func patterns(in node: Any) -> [String] {
        if let object = node as? [String: Any] {
            let own = (object["pattern"] as? String).map { [$0] } ?? []
            return own + object.values.flatMap(patterns(in:))
        }
        return (node as? [Any])?.flatMap(patterns(in:)) ?? []
    }

    @Test("CT-13 every string pattern in the schema is one the models check")
    func patternsMatch() {
        let inSchema = Set(reachable.flatMap { Self.patterns(in: defs[$0] ?? [:]) })
        #expect(inSchema == Set(ContentPattern.allCases.map(\.rawValue)))
    }
}
