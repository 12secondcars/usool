import Foundation
import SwiftData

/// Every step `UsoolStoreOpener` takes that changes the disk: its own file calls, and opening the store, which runs
/// any pending migration stage and may rewrite the store's files. The app uses `LiveStoreDisk`. Tests inject a disk
/// that stops for good at a chosen step, as a kill would, and check that the next launch loses nothing.
protocol StoreDisk {
    func exists(_ url: URL) -> Bool
    /// Makes the folder, and any missing parent, with the store's protection class.
    func makeFolder(_ url: URL) throws
    /// Fails if something is already at `destination`.
    func copy(_ source: URL, to destination: URL) throws
    /// A rename within the store's folder. Fails if something is already at `destination`.
    func move(_ source: URL, to destination: URL) throws
    /// Removes a file, or a folder and everything in it.
    func remove(_ url: URL) throws
    /// Writes all of `data` or nothing: an auxiliary file first, then a rename onto `url`.
    func writeWhole(_ data: Data, to url: URL) throws
    func contents(of url: URL) throws -> Data
    /// Opens the store with `open`.
    func openStore(_ open: () throws -> ModelContainer) throws -> ModelContainer
}

/// `FileManager` and the real open.
struct LiveStoreDisk: StoreDisk {
    private var manager: FileManager { .default }

    func exists(_ url: URL) -> Bool {
        manager.fileExists(atPath: url.path(percentEncoded: false))
    }

    func makeFolder(_ url: URL) throws {
        try manager.createDirectory(
            at: url,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: UsoolModelContainer.storeProtection]
        )
    }

    func copy(_ source: URL, to destination: URL) throws {
        try manager.copyItem(at: source, to: destination)
    }

    func move(_ source: URL, to destination: URL) throws {
        try manager.moveItem(at: source, to: destination)
    }

    func remove(_ url: URL) throws {
        try manager.removeItem(at: url)
    }

    func writeWhole(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
    }

    func contents(of url: URL) throws -> Data {
        try Data(contentsOf: url)
    }

    func openStore(_ open: () throws -> ModelContainer) throws -> ModelContainer {
        try open()
    }
}
