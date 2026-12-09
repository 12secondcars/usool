import Foundation

/// The store's files, kept as one unit, and the folder they wait in while the store opens.
///
/// The unit is `Usool.store`, `Usool.store-wal` and `Usool.store-shm`, whichever exist. The write-ahead log holds
/// saves not yet folded into the store, so a store without its `-wal` is an older store.
///
/// **The marker.** The folder counts as a backup only once `backup-complete` is in it. `make()` writes the marker
/// last, after every file of the unit is copied, and it lists those files. `discard()` removes it first. So a
/// folder without a marker is a copy that a kill cut short, or what is left of a backup being removed. Either way
/// the store's own files are the real ones: the folder is removed without touching them and is never put back.
///
/// **Putting it back is resumable.** A listed file still in the folder has not been put back yet: the store's file
/// of that name, if there is one, is removed and the copy is moved into its place. A listed file gone from the
/// folder was moved back by an earlier try that was cut short; it is left alone. Files of the unit that the marker
/// does not list (a `-wal` the failed open made) are removed, so SQLite never applies them to the old store. The
/// marker goes only once every file is back. A kill at any step leaves either the marker, and the next launch
/// carries on, or a store that is already whole.
///
/// **Protection.** The folder, each copy and the marker get `UsoolModelContainer.storeProtection` through the
/// `FileProtectionControl` seam, like the store.
struct StoreBackup<Disk: StoreDisk, Protection: FileProtectionControl> {
    enum State: Equatable {
        case absent
        /// A folder without its marker.
        case unfinished
        case complete
    }

    let store: URL
    let folder: URL
    let disk: Disk
    let protection: Protection

    var state: State {
        guard disk.exists(folder) else { return .absent }
        return disk.exists(marker) ? .complete : .unfinished
    }

    /// Copies the unit into a new folder, then writes the marker. The folder must not exist yet.
    func make() throws {
        try disk.makeFolder(folder)
        try protect(folder)
        var copied: [String] = []
        for file in unit where disk.exists(file) {
            try disk.copy(file, to: copy(of: file))
            try protect(copy(of: file))
            copied.append(file.lastPathComponent)
        }
        try disk.writeWhole(StoreBackupMarker(files: copied).encoded(), to: marker)
        try protect(marker)
    }

    /// Makes the unit exactly what the marker lists, byte for byte, then removes the backup. Run again after a kill
    /// at any step, it carries on from where it stopped. If the marker can't be read it throws before changing
    /// anything.
    func restore() throws {
        let names = unit.map(\.lastPathComponent)
        let listed = Set(try StoreBackupMarker(decoding: disk.contents(of: marker), unit: names).files)
        for file in unit where !listed.contains(file.lastPathComponent) && disk.exists(file) {
            try disk.remove(file)
        }
        for file in unit where listed.contains(file.lastPathComponent) && disk.exists(copy(of: file)) {
            if disk.exists(file) {
                try disk.remove(file)
            }
            try disk.move(copy(of: file), to: file)
        }
        try discard()
    }

    /// Removes the backup: the marker first, so nothing in the folder is trusted once removal begins.
    func discard() throws {
        if disk.exists(marker) {
            try disk.remove(marker)
        }
        if disk.exists(folder) {
            try disk.remove(folder)
        }
    }

    /// The SQLite file, its write-ahead log and its shared-memory index.
    private var unit: [URL] {
        ["", "-wal", "-shm"].map { URL(filePath: store.path(percentEncoded: false) + $0) }
    }

    private var marker: URL { folder.appending(path: StoreBackupMarker.fileName) }

    private func copy(of file: URL) -> URL { folder.appending(path: file.lastPathComponent) }

    private func protect(_ url: URL) throws {
        try protection.set(UsoolModelContainer.storeProtection, atPath: url.path(percentEncoded: false))
    }
}

/// The `backup-complete` file: which files of the unit the backup holds, as `{"files":[…],"format":1}`.
///
/// A kill can leave a marker that the next app version finds after an update, so every later version reads every
/// format before its own. A marker this version can't read stops the open (read-only) with nothing touched.
struct StoreBackupMarker: Codable, Equatable {
    static let fileName = "backup-complete"
    static let currentFormat = 1

    /// The marker is not this JSON, has a format this version can't read, or lists a file outside the unit.
    struct Unreadable: Error {}

    let format: Int
    let files: [String]

    init(files: [String]) {
        format = Self.currentFormat
        self.files = files
    }

    init(decoding data: Data, unit: [String]) throws {
        guard let marker = try? JSONDecoder().decode(Self.self, from: data),
              marker.format == Self.currentFormat,
              Set(marker.files).isSubset(of: unit),
              Set(marker.files).count == marker.files.count
        else { throw Unreadable() }
        self = marker
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }
}
