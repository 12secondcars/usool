import Foundation

/// The seam for setting and reading a file's Data Protection class, so a test can fail when protection is not
/// applied. The real implementation uses `FileManager`; tests pass a fake because the simulator has no Data
/// Protection and does not report the attribute.
public protocol FileProtectionControl: Sendable {
    func set(_ protection: FileProtectionType, atPath path: String) throws
    /// The protection class the file system reports, or nil when it reports none.
    func protection(atPath path: String) -> FileProtectionType?
}

/// `FileManager`'s `.protectionKey` attribute.
public struct LiveFileProtection: FileProtectionControl {
    public init() {}

    public func set(_ protection: FileProtectionType, atPath path: String) throws {
        try FileManager.default.setAttributes([.protectionKey: protection], ofItemAtPath: path)
    }

    public func protection(atPath path: String) -> FileProtectionType? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        return attributes?[.protectionKey] as? FileProtectionType
    }
}

extension UsoolModelContainer {
    /// The store folder and every store file that exists, which do not read back as `storeProtection`.
    /// Empty means protection is applied. On a simulator the live file system reports none, so a device
    /// run is the real check.
    public static func unprotectedPaths(url: URL, protection: some FileProtectionControl) -> [String] {
        // Paths unencoded: `path()` would turn "Application Support" into "Application%20Support".
        let store = url.path(percentEncoded: false)
        var paths = [url.deletingLastPathComponent().path(percentEncoded: false)]
        for suffix in ["", "-wal", "-shm"] where FileManager.default.fileExists(atPath: store + suffix) {
            paths.append(store + suffix)
        }
        return paths.filter { protection.protection(atPath: $0) != storeProtection }
    }
}
