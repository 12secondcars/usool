import CryptoKit
import Foundation

/// The two files that make a content pack: `content-pack.json` and `manifest.json`.
public struct ContentPackFiles: Sendable, Equatable {
    public let pack: Data
    public let manifest: Data

    public init(pack: Data, manifest: Data) {
        self.pack = pack
        self.manifest = manifest
    }
}

/// Where the loaded pack came from.
public enum ContentSource: Sendable, Equatable {
    case bundled
    case downloaded
}

public struct ContentLoadResult: Sendable {
    public let store: ContentStore
    public let source: ContentSource
    /// Why a downloaded pack was refused, when one was offered and the bundled pack is in use. For a breadcrumb.
    public let candidateRejection: ContentVerificationFailure?
}

/// Loads and verifies content packs (ARCHITECTURE §5.4, CT-12).
///
/// The bundled pack must verify or loading throws. A downloaded pack is used only if it verifies completely and
/// is newer than the bundled one; any failure at all, whatever its cause, means the bundled pack (fail closed).
public enum ContentLoader {
    /// Reads the bundled pack from `bundle` (the app's main bundle).
    public static func bundledFiles(in bundle: Bundle) throws(ContentLoadError) -> ContentPackFiles {
        func read(_ name: String) throws(ContentLoadError) -> Data {
            guard let url = bundle.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else {
                throw .bundledFileMissing("\(name).json")
            }
            return data
        }
        return ContentPackFiles(pack: try read("content-pack"), manifest: try read("manifest"))
    }

    /// Lowercase hex SHA-256 of exactly these bytes, the digest `tools/build_content/pack.py` puts in the manifest.
    public static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// - Parameters:
    ///   - bundled: the pack shipped in the app.
    ///   - candidate: a downloaded pack, if one is stored.
    ///   - appVersion: the running app's version, for `minAppVersion`.
    ///   - options: how unknown block types are handled; see `ContentDecodingOptions.standard`.
    public static func load(
        bundled: ContentPackFiles,
        candidate: ContentPackFiles? = nil,
        appVersion: String,
        options: ContentDecodingOptions = ContentDecodingOptions()
    ) throws(ContentLoadError) -> ContentLoadResult {
        let base: ContentStore
        do {
            base = try verify(bundled, options: options)
        } catch {
            throw .bundledPackInvalid(error)
        }
        guard let candidate else {
            return ContentLoadResult(store: base, source: .bundled, candidateRejection: nil)
        }
        do {
            let store = try verify(candidate, options: options)
            try requireUsable(store.manifest, appVersion: appVersion)
            try requireNewer(store.manifest.version, than: base.manifest.version)
            return ContentLoadResult(store: store, source: .downloaded, candidateRejection: nil)
        } catch {
            return ContentLoadResult(store: base, source: .bundled, candidateRejection: error)
        }
    }

    /// Checks the manifest, then the hash, then decodes the pack. Hashing comes before decoding so unverified
    /// bytes never reach the models.
    static func verify(
        _ files: ContentPackFiles,
        options: ContentDecodingOptions
    ) throws(ContentVerificationFailure) -> ContentStore {
        let decoder = ContentJSON.decoder(options: options)
        let manifest: Manifest
        do {
            manifest = try decoder.decode(Manifest.self, from: files.manifest)
        } catch {
            throw .manifestUnreadable(ContentJSON.describe(error))
        }
        guard manifest.schemaVersion == ContentSchema.version else {
            throw .unsupportedSchema(found: manifest.schemaVersion)
        }
        guard sha256Hex(files.pack) == manifest.sha256 else { throw .hashMismatch }
        let pack: ContentPack
        do {
            pack = try decoder.decode(ContentPack.self, from: files.pack)
        } catch {
            throw .packUnreadable(ContentJSON.describe(error))
        }
        guard pack.schemaVersion == ContentSchema.version else {
            throw .unsupportedSchema(found: pack.schemaVersion)
        }
        guard pack.version == manifest.version else { throw .manifestDisagrees(field: "version") }
        guard pack.lessons.count == manifest.lessonCount else { throw .manifestDisagrees(field: "lessonCount") }
        return try ContentStore(pack: pack, manifest: manifest)
    }

    private static func requireUsable(_ manifest: Manifest, appVersion: String) throws(ContentVerificationFailure) {
        guard let app = DottedVersion(appVersion) else { throw .versionUnreadable(appVersion) }
        guard let minimum = DottedVersion(manifest.minAppVersion) else {
            throw .versionUnreadable(manifest.minAppVersion)
        }
        if minimum > app {
            throw .appTooOld(minAppVersion: manifest.minAppVersion, appVersion: appVersion)
        }
    }

    private static func requireNewer(_ candidate: String, than bundled: String) throws(ContentVerificationFailure) {
        guard let new = DottedVersion(candidate) else { throw .versionUnreadable(candidate) }
        guard let old = DottedVersion(bundled) else { throw .versionUnreadable(bundled) }
        if new <= old { throw .notNewer(candidate: candidate, bundled: bundled) }
    }
}
