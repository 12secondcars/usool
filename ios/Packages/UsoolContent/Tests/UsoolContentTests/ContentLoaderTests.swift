import CryptoKit
import Foundation
import Testing
@testable import UsoolContent

/// Builds packs for the loader tests from the real bundled pack, hashing them the way `pack.py` does.
enum PackFactory {
    static func bundled() throws -> ContentPackFiles {
        ContentPackFiles(
            pack: try RepoFiles.data(RepoFiles.bundledPack),
            manifest: try RepoFiles.data(RepoFiles.bundledManifest)
        )
    }

    /// A candidate whose pack and manifest are edited, with the manifest hash recomputed unless `rehash` is false.
    static func candidate(
        version: String? = "99.0.0",
        rehash: Bool = true,
        pack edit: (inout [String: Any]) -> Void = { _ in },
        manifest editManifest: (inout [String: Any]) -> Void = { _ in }
    ) throws -> ContentPackFiles {
        let base = try bundled()
        var pack = try RawJSON.object(base.pack)
        var manifest = try RawJSON.object(base.manifest)
        if let version {
            pack["version"] = version
            manifest["version"] = version
        }
        edit(&pack)
        editManifest(&manifest)
        let packData = try JSONSerialization.data(withJSONObject: pack, options: [.sortedKeys, .withoutEscapingSlashes])
        if rehash { manifest["sha256"] = ContentLoader.sha256Hex(packData) }
        let manifestData = try JSONSerialization.data(withJSONObject: manifest, options: [.sortedKeys])
        return ContentPackFiles(pack: packData, manifest: manifestData)
    }
}

struct ContentLoaderTests {
    let appVersion = "1.0.0"

    @Test("CT-12 the manifest SHA-256 is the SHA-256 of the bundled pack's exact bytes")
    func hashParity() throws {
        let files = try PackFactory.bundled()
        let manifest = try decodeStrictly(Manifest.self, from: files.manifest)
        #expect(ContentLoader.sha256Hex(files.pack) == manifest.sha256)
        #expect(SHA256.hash(data: files.pack).map { String(format: "%02x", $0) }.joined() == manifest.sha256)
    }

    @Test("CT-12 the bundled pack loads and is the source")
    func bundledLoads() throws {
        let result = try ContentLoader.load(bundled: PackFactory.bundled(), appVersion: appVersion)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == nil)
        #expect(result.store.lessons.count == result.store.manifest.lessonCount)
    }

    @Test("CT-12 a tampered pack is rejected and the bundled pack is used")
    func tamperedPackRejected() throws {
        var tampered = try PackFactory.candidate(rehash: false) { _ in }
        // Flip one byte inside the pack, leave the manifest hash alone.
        var bytes = [UInt8](tampered.pack)
        let index = bytes.count / 2
        bytes[index] ^= 0x01
        tampered = ContentPackFiles(pack: Data(bytes), manifest: tampered.manifest)
        let result = try ContentLoader.load(
            bundled: PackFactory.bundled(), candidate: tampered, appVersion: appVersion
        )
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .hashMismatch)
    }

    @Test("CT-12 a newer schema is rejected and the bundled pack is used")
    func newerSchemaRejected() throws {
        let newer = try PackFactory.candidate(
            pack: { $0["schemaVersion"] = "2.0.0" }, manifest: { $0["schemaVersion"] = "2.0.0" }
        )
        let result = try ContentLoader.load(bundled: PackFactory.bundled(), candidate: newer, appVersion: appVersion)
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .unsupportedSchema(found: "2.0.0"))
    }

    @Test("CT-12 a pack that needs a newer app is rejected and the bundled pack is used")
    func tooNewMinAppVersionRejected() throws {
        let tooNew = try PackFactory.candidate(manifest: { $0["minAppVersion"] = "1.0.1" })
        let result = try ContentLoader.load(bundled: PackFactory.bundled(), candidate: tooNew, appVersion: "1.0.0")
        #expect(result.source == .bundled)
        #expect(result.candidateRejection == .appTooOld(minAppVersion: "1.0.1", appVersion: "1.0.0"))
    }

    @Test("CT-12 a newer verified pack is accepted, including when minAppVersion equals the app version")
    func newerVerifiedPackAccepted() throws {
        let newer = try PackFactory.candidate(version: "99.0.0")
        let result = try ContentLoader.load(bundled: PackFactory.bundled(), candidate: newer, appVersion: "1.0.0")
        #expect(result.source == .downloaded)
        #expect(result.store.version == "99.0.0")
        #expect(result.candidateRejection == nil)
    }

    @Test("CT-12 a pack that is not newer than the bundled one is not used")
    func notNewerRejected() throws {
        let same = try PackFactory.candidate(version: nil)
        let result = try ContentLoader.load(bundled: PackFactory.bundled(), candidate: same, appVersion: appVersion)
        #expect(result.source == .bundled)
        guard case .notNewer = result.candidateRejection else {
            Issue.record("expected notNewer, got \(String(describing: result.candidateRejection))")
            return
        }
    }

    @Test("CT-12 minAppVersion compares numerically, not as text")
    func versionsCompareNumerically() throws {
        let needs = try PackFactory.candidate(manifest: { $0["minAppVersion"] = "1.10.0" })
        let old = try ContentLoader.load(bundled: PackFactory.bundled(), candidate: needs, appVersion: "1.9.0")
        #expect(old.source == .bundled)
        let current = try ContentLoader.load(bundled: PackFactory.bundled(), candidate: needs, appVersion: "1.10")
        #expect(current.source == .downloaded)
    }

    @Test("CT-12 rejection fails closed: garbage, bad manifests and bad versions all mean the bundled pack")
    func failsClosed() throws {
        let valid = try PackFactory.candidate()
        let candidates: [Case] = [
            Case("empty files", ContentPackFiles(pack: Data(), manifest: Data()), "1.0.0"),
            Case("not json", ContentPackFiles(pack: Data("nope".utf8), manifest: valid.manifest), "1.0.0"),
            Case("manifest with an extra key", try PackFactory.candidate(manifest: { $0["extra"] = 1 }), "1.0.0"),
            Case("lesson count disagrees", try PackFactory.candidate(manifest: { $0["lessonCount"] = 0 }), "1.0.0"),
            Case("bad minAppVersion", try PackFactory.candidate(manifest: { $0["minAppVersion"] = "x" }), "1.0.0"),
            Case("malformed app version", valid, "beta"),
            Case("pack does not decode", try PackFactory.candidate(pack: { $0["lessons"] = "none" }), "1.0.0"),
            Case("duplicate lesson id", try duplicateLesson(), "1.0.0"),
        ]
        for item in candidates {
            let (name, app) = (item.name, item.appVersion)
            let result = try ContentLoader.load(
                bundled: PackFactory.bundled(), candidate: item.files, appVersion: app
            )
            #expect(result.source == .bundled, "\(name)")
            #expect(result.candidateRejection != nil, "\(name)")
        }
    }

    private struct Case {
        let name: String
        let files: ContentPackFiles
        let appVersion: String

        init(_ name: String, _ files: ContentPackFiles, _ appVersion: String) {
            self.name = name
            self.files = files
            self.appVersion = appVersion
        }
    }

    private func duplicateLesson() throws -> ContentPackFiles {
        try PackFactory.candidate(
            pack: { pack in
                var lessons = pack["lessons"] as? [Any] ?? []
                if let first = lessons.first { lessons.append(first) }
                pack["lessons"] = lessons
            },
            manifest: { manifest in manifest["lessonCount"] = (manifest["lessonCount"] as? Int ?? 0) + 1 }
        )
    }

    @Test("CT-12 a bundled pack that fails verification is a loud typed error, never an empty store")
    func invalidBundledThrows() throws {
        let good = try PackFactory.bundled()
        var bytes = [UInt8](good.pack)
        bytes[bytes.count / 2] ^= 0x01
        let broken = ContentPackFiles(pack: Data(bytes), manifest: good.manifest)
        #expect(throws: ContentLoadError.bundledPackInvalid(.hashMismatch)) {
            try ContentLoader.load(bundled: broken, appVersion: appVersion)
        }
        #expect(throws: ContentLoadError.self) {
            try ContentLoader.load(bundled: ContentPackFiles(pack: Data(), manifest: Data()), appVersion: appVersion)
        }
    }

    @Test("CT-12 the full pack loads in under 150 ms")
    func loadsFast() throws {
        let files = try PackFactory.bundled()
        _ = try ContentLoader.load(bundled: files, appVersion: appVersion)  // warm up
        let clock = ContinuousClock()
        var best = Duration.seconds(10)
        for _ in 0..<5 {
            let elapsed = try clock.measure { _ = try ContentLoader.load(bundled: files, appVersion: appVersion) }
            best = min(best, elapsed)
        }
        #expect(best < .milliseconds(150), "best of 5 loads: \(best)")
    }
}

struct ContentStoreTests {
    private func store() throws -> ContentStore {
        try ContentLoader.load(bundled: PackFactory.bundled(), appVersion: "1.0.0").store
    }

    @Test("CT-13 every lesson in the pack is found by id, in pack order")
    func lessonsById() throws {
        let store = try store()
        let raw = try RawJSON.object(PackFactory.bundled().pack)
        let ids = raw.objects("lessons").compactMap { $0["id"] as? String }
        #expect(store.lessons.map(\.id) == ids)
        for id in ids { #expect(store.lesson(id: id)?.id == id) }
        #expect(store.lesson(id: "no.such.lesson") == nil)
    }

    @Test("CT-13 stages list their lessons in path order and each lesson knows its stage")
    func stageLookups() throws {
        let store = try store()
        for lesson in store.lessons {
            #expect(store.stage(forLesson: lesson)?.id == lesson.stageId)
        }
        for stage in store.stages {
            let held = store.lessons(inStage: stage.id).map(\.id)
            #expect(held == stage.lessonIds.filter { store.lesson(id: $0) != nil }, "stage \(stage.id)")
        }
        #expect(store.lessons(inStage: "none").isEmpty)
    }

    @Test("CT-13 words, names, check-ins and the tour come from the pack")
    func otherLookups() throws {
        let store = try store()
        for word in store.words { #expect(store.word(id: word.id) == word) }
        for name in store.names { #expect(store.name(number: name.number) == name) }
        for checkIn in store.pack.checkIns {
            #expect(store.checkIn(id: checkIn.id) == checkIn)
            #expect(store.checkIn(forLesson: checkIn.lessonId) == checkIn)
        }
        #expect(store.tour == store.pack.tour)
        for lesson in store.lessons where lesson.checkInId != nil {
            #expect(store.checkIn(id: lesson.checkInId ?? "")?.lessonId == lesson.id, "lesson \(lesson.id)")
        }
        for lesson in store.lessons {
            let expected = (lesson.wordIds ?? []).filter { store.word(id: $0) != nil }
            #expect(store.words(forLesson: lesson).map(\.id) == expected)
        }
    }

    @Test("CT-13 the store is Sendable and readable from another task")
    func sendable() async throws {
        let store = try store()
        let count = await Task.detached { store.lessons.count }.value
        #expect(count == store.manifest.lessonCount)
    }
}
