import Foundation
import Testing
@testable import UsoolContent

/// Files outside the package, found from this file's path so the same code works under `swift test`
/// and `xcodebuild test` on the simulator (which can read the host's checkout).
enum RepoFiles {
    /// `<repo>/ios/Packages/UsoolContent/Tests/UsoolContentTests/ContentTestSupport.swift`, six levels down.
    static let root: URL = {
        var url = URL(filePath: #filePath)
        for _ in 0..<6 {
            url.deleteLastPathComponent()
        }
        return url
    }()

    /// The pack the app bundles (`make content` writes it; ARCHITECTURE §5.4).
    static var bundledPack: URL { root.appending(path: "ios/Usool/Resources/content-pack.json") }
    static var bundledManifest: URL { root.appending(path: "ios/Usool/Resources/manifest.json") }
    static var contentSchema: URL { root.appending(path: "content/content-schema.json") }

    static func data(_ url: URL) throws -> Data {
        let path = url.path(percentEncoded: false)
        guard FileManager.default.fileExists(atPath: path) else {
            throw MissingFile(path: path)
        }
        return try Data(contentsOf: url)
    }

    struct MissingFile: Error, CustomStringConvertible {
        let path: String
        var description: String { "\(path) is missing. Run `make content` to build and copy the pack." }
    }
}

/// Fixture files bundled with the test target (`Fixtures/`).
enum Fixtures {
    static func data(_ name: String) throws -> Data {
        let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures/Schema")
        guard let url else {
            throw RepoFiles.MissingFile(path: "Fixtures/Schema/\(name).json")
        }
        return try Data(contentsOf: url)
    }

    static func json(_ name: String) throws -> Any {
        try JSONSerialization.jsonObject(with: data(name))
    }
}

/// A JSON object or array, kept as bytes so it can be a `Sendable` test argument.
struct JSONFixture: Sendable, CustomTestStringConvertible {
    let name: String
    let kind: String
    let data: Data
    let message: String

    var testDescription: String { name }

    init(name: String, kind: String = "", json: Any, message: String = "") throws {
        self.name = name
        self.kind = kind
        self.data = try JSONSerialization.data(withJSONObject: json, options: [.fragmentsAllowed])
        self.message = message
    }

    /// Reads `[{name, data, message?, kind?}]`.
    static func list(_ entries: Any) throws -> [JSONFixture] {
        guard let entries = entries as? [[String: Any]] else { throw BadFixture() }
        return try entries.map { entry in
            guard let name = entry["name"] as? String, let json = entry["data"] else { throw BadFixture() }
            return try JSONFixture(
                name: name,
                kind: entry["kind"] as? String ?? "",
                json: json,
                message: entry["message"] as? String ?? ""
            )
        }
    }

    struct BadFixture: Error {}
}

/// Raw JSON access for comparing what the models decoded with what the file holds.
enum RawJSON {
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw JSONFixture.BadFixture()
        }
        return object
    }
}

extension Dictionary where Key == String, Value == Any {
    func array(_ key: String) -> [Any] { self[key] as? [Any] ?? [] }
    func objects(_ key: String) -> [[String: Any]] { self[key] as? [[String: Any]] ?? [] }
    func object(_ key: String) -> [String: Any] { self[key] as? [String: Any] ?? [:] }
}

/// Decodes with unknown blocks failing loudly, the policy for debug builds and every test.
func decodeStrictly<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
    try ContentJSON.decoder(options: ContentDecodingOptions(unknownBlocks: .fail)).decode(type, from: data)
}

/// Expects decoding to throw, with `message` in the error's description.
func expectDecodingFails<T: Decodable>(
    _ type: T.Type,
    _ fixture: JSONFixture,
    sourceLocation: SourceLocation = #_sourceLocation
) {
    do {
        _ = try decodeStrictly(type, from: fixture.data)
        Issue.record(
            "\(fixture.name): decoded, but it should fail with \(fixture.message)",
            sourceLocation: sourceLocation
        )
    } catch {
        let description = ContentJSON.describe(error)
        #expect(
            description.contains(fixture.message),
            "\(fixture.name): \(description)",
            sourceLocation: sourceLocation
        )
    }
}
