import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// A file system that remembers protection attributes, or pretends to and forgets them.
final class FakeProtection: FileProtectionControl, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [String: FileProtectionType] = [:]
    let remembers: Bool
    init(remembers: Bool) { self.remembers = remembers }

    func set(_ protection: FileProtectionType, atPath path: String) throws {
        lock.withLock { if remembers { stored[path] = protection } }
    }

    func protection(atPath path: String) -> FileProtectionType? {
        lock.withLock { stored[path] }
    }
}

struct FileProtectionTests {
    private func makeURL() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "UsoolProtection-\(UUID().uuidString)", directoryHint: .isDirectory)
            .appending(path: "Usool.store")
    }

    @Test("DB-1 onDisk applies .complete to the folder and every store file through the seam")
    func appliesComplete() throws {
        let url = makeURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let fake = FakeProtection(remembers: true)
        let container = try UsoolModelContainer.onDisk(url: url, protection: fake)
        let context = ModelContext(container)
        context.insert(HeartCheckin(state: "obey", createdAt: Date()))
        try context.save()
        #expect(fake.protection(atPath: url.deletingLastPathComponent().path()) == .complete)
        #expect(fake.protection(atPath: url.path()) == .complete)
        #expect(UsoolModelContainer.unprotectedPaths(url: url, protection: fake).isEmpty)
    }

    @Test("DB-1 the check fails when protection is not applied")
    func detectsMissingProtection() throws {
        let url = makeURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let forgetful = FakeProtection(remembers: false)
        _ = try UsoolModelContainer.onDisk(url: url, protection: forgetful)
        let missing = UsoolModelContainer.unprotectedPaths(url: url, protection: forgetful)
        #expect(missing.contains(url.deletingLastPathComponent().path()))
        #expect(missing.contains(url.path()))
    }

    @Test("DB-1 the real file system reads back .complete on a device; a simulator reports no class")
    func realFileSystem() throws {
        let url = makeURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        _ = try UsoolModelContainer.onDisk(url: url)
        let missing = UsoolModelContainer.unprotectedPaths(url: url, protection: LiveFileProtection())
        #if targetEnvironment(simulator)
        // The simulator has no Data Protection. The seam is proven with the fakes above; the real-device check
        // is on Josh's list.
        // Observed on the iOS 26.5 simulator: every path reads back nil. Anything it does report must be .complete.
        for path in missing {
            let reported = LiveFileProtection().protection(atPath: path)
            #expect(reported == nil || reported == .complete)
        }
        #else
        #expect(missing.isEmpty)
        #endif
    }
}
