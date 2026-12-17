import Foundation
import Testing

/// UsoolUI is values in, closures out (ARCHITECTURE: view models and data access live in UsoolFeatures). This is the
/// one test of that for the whole package: every source file may import only what the package really uses today,
/// and none may name an API that stores, fetches, locates, notifies, authenticates or logs.
@Suite("UsoolUI package imports")
struct PackageImportsTests {
    /// Exactly what the package imports today (counted from the sources when this test was written).
    static let allowedModules: Set<String> = ["SwiftUI", "UsoolDesign", "Foundation", "UIKit"]

    /// Persistence, network, location, notification, biometric and logging APIs.
    static let deniedAPIs = [
        "UserDefaults", "@AppStorage", "FileManager", "URLSession", "CLLocationManager", "UNUserNotificationCenter",
        "LAContext", "print(", "Logger(", "os_log",
    ]

    /// `import X`, with attributes (`@_exported`, `@preconcurrency`) and an access modifier before it, and the
    /// scoped form (`import struct Foundation.Date`) reduced to its module.
    private static let importPattern = try? NSRegularExpression(
        pattern: #"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|package|private|fileprivate|open)\s+)?"#
            + #"import\s+(?:(?:struct|class|enum|protocol|typealias|func|var|let)\s+)?([A-Za-z_]\w*)"#,
        options: [.anchorsMatchLines]
    )

    static func importedModules(in source: String) -> [String] {
        guard let pattern = importPattern else { return [] }
        let range = NSRange(source.startIndex..., in: source)
        return pattern.matches(in: source, range: range).compactMap { match in
            Range(match.range(at: 1), in: source).map { String(source[$0]) }
        }
    }

    /// The source without `//` comments, so a comment that names an API (to say it is not used) does not count.
    static func code(of source: String) -> String {
        source.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? String(line)
        }.joined(separator: "\n")
    }

    static func deniedAPIsUsed(in source: String) -> [String] {
        let text = code(of: source)
        return deniedAPIs.filter { text.contains($0) }
    }

    private static var sourceFiles: [URL] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/UsoolUI", isDirectory: true)
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
        return (files?.compactMap { $0 as? URL } ?? []).filter { $0.pathExtension == "swift" }
    }

    // The scanner itself, with positive controls

    @Test func theImportPatternAcceptsAttributesAccessModifiersAndScopedImports() {
        let source = """
        import SwiftUI
        @_exported import UsoolDesign
        public import Foundation
        @preconcurrency import UIKit
        package import Observation
        import struct Foundation.Date
        let notAnImport = "import Network"
        """
        #expect(
            Self.importedModules(in: source)
                == ["SwiftUI", "UsoolDesign", "Foundation", "UIKit", "Observation", "Foundation"]
        )
    }

    @Test func theDenyScanSeesEachForbiddenAPIAndIgnoresComments() {
        for api in Self.deniedAPIs {
            #expect(Self.deniedAPIsUsed(in: "let x = \(api)").contains(api), "\(api)")
        }
        #expect(Self.deniedAPIsUsed(in: "// we never call print( or UserDefaults").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let ordinary = 1").isEmpty)
    }

    // The package

    @Test func thereAreSourcesToScan() {
        #expect(Self.sourceFiles.count > 50)
    }

    @Test func everySourceFileImportsOnlyWhatThePackageUses() throws {
        for file in Self.sourceFiles {
            let text = try String(contentsOf: file, encoding: .utf8)
            let modules = Set(Self.importedModules(in: text))
            #expect(modules.isSubset(of: Self.allowedModules), "\(file.lastPathComponent) imports \(modules)")
        }
    }

    @Test func noSourceFileNamesAPersistenceNetworkLocationNotificationBiometricOrLoggingAPI() throws {
        for file in Self.sourceFiles {
            let text = try String(contentsOf: file, encoding: .utf8)
            let used = Self.deniedAPIsUsed(in: text)
            #expect(used.isEmpty, "\(file.lastPathComponent): \(used)")
        }
    }
}
