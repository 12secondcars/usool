import Foundation
import SwiftData
@testable import UsoolData

/// One step the store opener takes that changes the disk. Paths are relative to the store's folder, for example
/// `Usool.store.migration-backup/Usool.store-wal`.
enum DiskStep: Equatable, Sendable, CustomStringConvertible {
    case makeFolder(String)
    case copy(String, into: String)
    case move(String, onto: String)
    case remove(String)
    case write(String)
    /// Opening the store, which runs any pending migration stage.
    case openStore

    var description: String {
        switch self {
        case let .makeFolder(path): "make folder \(path)"
        case let .copy(source, destination): "copy \(source) to \(destination)"
        case let .move(source, destination): "move \(source) to \(destination)"
        case let .remove(path): "remove \(path)"
        case let .write(path): "write \(path)"
        case .openStore: "open the store"
        }
    }
}

/// Every step every launch took, in order, across launches. It checks the rule a resumable restore keeps: a file
/// moved back from the backup is never removed again until that backup is gone (its marker or folder removed).
final class DiskJournal {
    private(set) var steps: [DiskStep] = []
    private(set) var violations: [String] = []
    private var putBack: Set<String> = []

    func record(_ step: DiskStep) {
        steps.append(step)
        switch step {
        case let .move(_, destination):
            putBack.insert(destination)
        case let .remove(path):
            if putBack.contains(path) {
                violations.append("removed \(path) after moving it back from the backup")
            }
            if path == KillPaths.marker || path == KillPaths.backupFolder {
                // That backup is no longer trusted, so its restore is over.
                putBack.removeAll()
            }
        default:
            break
        }
    }
}

/// The relative paths the kill tests name.
enum KillPaths {
    static let store = "Usool.store"
    static let wal = "Usool.store-wal"
    static let shm = "Usool.store-shm"
    static let backupFolder = "Usool.store.migration-backup"
    static let marker = inBackup("backup-complete")

    static func inBackup(_ name: String) -> String { "\(backupFolder)/\(name)" }
}

/// A `StoreDisk` that does the real thing until a chosen step, then stops for good, as a killed app would: that
/// step and every later one change nothing and throw `Killed`. Reads still answer; they change nothing.
final class KillableDisk: StoreDisk {
    struct Killed: Error {}

    enum Kill: Sendable, Equatable {
        case never
        /// Before this launch's step number `n`, counting from 0.
        case beforeStep(Int)
        /// Before the first step that is this one.
        case before(DiskStep)
        /// Before the step that follows the first one that is this one.
        case after(DiskStep)
        /// Partway through opening the store: its files are left half rewritten, then the launch stops.
        case duringOpen
    }

    private let live = LiveStoreDisk()
    private let root: String
    private let kill: Kill
    private let journal: DiskJournal
    /// This launch's steps that began. A step the kill stopped before is not in it; an open that threw is.
    private(set) var steps: [DiskStep] = []
    private(set) var wasKilled = false
    /// Stores this launch opened. A killed app never closes its store, so they stay open until the test ends.
    private var opened: [ModelContainer] = []

    init(folder: URL, kill: Kill = .never, journal: DiskJournal = DiskJournal()) {
        root = folder.path(percentEncoded: false)
        self.kill = kill
        self.journal = journal
    }

    func exists(_ url: URL) -> Bool { live.exists(url) }

    func contents(of url: URL) throws -> Data { try live.contents(of: url) }

    func makeFolder(_ url: URL) throws {
        try step(.makeFolder(relative(url))) { try live.makeFolder(url) }
    }

    func copy(_ source: URL, to destination: URL) throws {
        try step(.copy(relative(source), into: relative(destination))) { try live.copy(source, to: destination) }
    }

    func move(_ source: URL, to destination: URL) throws {
        try step(.move(relative(source), onto: relative(destination))) { try live.move(source, to: destination) }
    }

    func remove(_ url: URL) throws {
        try step(.remove(relative(url))) { try live.remove(url) }
    }

    func writeWhole(_ data: Data, to url: URL) throws {
        try step(.write(relative(url))) { try live.writeWhole(data, to: url) }
    }

    func openStore(_ open: () throws -> ModelContainer) throws -> ModelContainer {
        if kill == .duringOpen, !wasKilled {
            steps.append(.openStore)
            journal.record(.openStore)
            leaveStoreHalfRewritten()
            wasKilled = true
            throw Killed()
        }
        let container = try step(.openStore) { try open() }
        opened.append(container)
        return container
    }

    /// What a migration cut short can leave: the store file's pages overwritten, a `-wal` the backup may not have,
    /// and no `-shm`.
    private func leaveStoreHalfRewritten() {
        let store = URL(filePath: root).appending(path: KillPaths.store)
        let wal = URL(filePath: root).appending(path: KillPaths.wal)
        let shm = URL(filePath: root).appending(path: KillPaths.shm)
        try? Data(repeating: 0xA5, count: 4096).write(to: store)
        try? Data(repeating: 0x5A, count: 4152).write(to: wal)
        try? FileManager.default.removeItem(at: shm)
    }

    @discardableResult
    private func step<T>(_ step: DiskStep, _ body: () throws -> T) throws -> T {
        guard !wasKilled else { throw Killed() }
        if shouldKill(before: step) {
            wasKilled = true
            throw Killed()
        }
        steps.append(step)
        journal.record(step)
        return try body()
    }

    private func shouldKill(before step: DiskStep) -> Bool {
        switch kill {
        case .never, .duringOpen: false
        case let .beforeStep(index): steps.count == index
        case let .before(target): step == target
        case let .after(target): steps.last == target
        }
    }

    private func relative(_ url: URL) -> String {
        var path = url.path(percentEncoded: false)
        if path.hasPrefix(root) { path.removeFirst(root.count) }
        return path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
