import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// The app keeps its store in `Application Support/Usool/`, and "Application Support" has a space in it. The other
/// migration tests use a scratch folder without one, so this suite opens the store where its path has to be
/// passed to `FileManager` unencoded.
@MainActor
struct StoreLocationTests {
    private func v1Fixture() throws -> StoreFixture {
        try #require(try StoreFixture.all().first { $0.version == "1.0.0" }, "the V1 store fixture is committed")
    }

    @Test("DB-2 the V1 store kept under Application Support, a folder name with a space, opens read-write")
    func storeUnderApplicationSupportOpens() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Application Support/Usool/Usool.store")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: v1Fixture().store, to: url)
        var failures: [StoreOpenFailure] = []

        let opened = try UsoolStoreOpener.open(at: url) { failures.append($0) }

        #expect(failures.isEmpty)
        #expect(opened.mode == .readWrite)
        #expect(try StoreSnapshot.capture(opened.container) == v1Fixture().expectedSnapshot())
    }

    @Test("DB-1 the store folder and files under Application Support get .complete at their real, unencoded paths")
    func protectionUsesUnencodedPaths() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Application Support/Usool/Usool.store")
        let fake = FakeProtection(remembers: true)

        let container = try UsoolModelContainer.onDisk(url: url, protection: fake)
        container.mainContext.insert(HeartCheckin(state: "obey", createdAt: V1Seed.start))
        try container.mainContext.save()

        let folder = url.deletingLastPathComponent().path(percentEncoded: false)
        #expect(folder.contains("Application Support"))
        #expect(fake.protection(atPath: folder) == .complete)
        #expect(fake.protection(atPath: url.path(percentEncoded: false)) == .complete)
    }

    @Test("DB-1 the protection check reads the real, unencoded paths under Application Support")
    func protectionCheckUsesUnencodedPaths() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Application Support/Usool/Usool.store")
        let fake = FakeProtection(remembers: true)
        _ = try UsoolModelContainer.onDisk(url: url, protection: fake)
        #expect(UsoolModelContainer.unprotectedPaths(url: url, protection: fake).isEmpty)

        let forgetful = FakeProtection(remembers: false)
        let missing = UsoolModelContainer.unprotectedPaths(url: url, protection: forgetful)
        #expect(missing.contains(url.deletingLastPathComponent().path(percentEncoded: false)))
        #expect(missing.contains(url.path(percentEncoded: false)))
    }
}
