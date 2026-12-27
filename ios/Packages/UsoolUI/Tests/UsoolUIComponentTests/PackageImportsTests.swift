import Foundation
import Testing

/// UsoolUI is values in, closures out (ARCHITECTURE: view models and data access live in UsoolFeatures). This is the
/// one test of that for the whole package: every source file may import only what the package really uses today,
/// and none may name an API that stores, fetches, locates, notifies, authenticates or logs.
@Suite("UsoolUI package imports")
struct PackageImportsTests {
    /// Exactly what the package imports today (counted from the sources when this test was written).
    /// `Accessibility` is Apple's framework for `AccessibilityNotification` (announcements), used by
    /// `LessonCompleteToast` (lane A); it posts to VoiceOver and reaches nothing outside the app.
    static let allowedModules: Set<String> = ["SwiftUI", "UsoolDesign", "Foundation", "UIKit", "Accessibility"]

    /// Persistence, network, location, notification, biometric, pasteboard, device identity, cloud key-value and
    /// logging APIs.
    static let deniedAPIs = [
        "UserDefaults", "@AppStorage", "@SceneStorage", "NSUbiquitousKeyValueStore", "FileManager", "URLSession",
        "URLRequest", "Data(contentsOf:", "CLLocationManager", "UNUserNotificationCenter", "LAContext",
        "UIPasteboard", "identifierForVendor", "print(", "debugPrint(", "dump(", "NSLog(", "Logger(", "os_log",
        "String(contentsOf:", ".write(to:", "NSUserActivity", ".userActivity(",
        "toFile:", "contentsOfFile:", "FileHandle",
    ]

    static func importedModules(in source: String) -> [String] { SwiftSourceScan.importedModules(in: source) }

    static func deniedAPIsUsed(in source: String) -> [String] { SwiftSourceScan.namesUsed(deniedAPIs, in: source) }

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

    @Test func importsJoinedBySemicolonsOrPrefixedByCommentsAreSeen() {
        #expect(Self.importedModules(in: "import SwiftUI; import Network") == ["SwiftUI", "Network"])
        #expect(Self.importedModules(in: "let a = 1; import CoreLocation") == ["CoreLocation"])
        #expect(Self.importedModules(in: "/* hello */ import Network") == ["Network"])
        #expect(Self.importedModules(in: "/* a\n b */ import MapKit") == ["MapKit"])
        #expect(Self.importedModules(in: "import SwiftUI // import Network") == ["SwiftUI"])
        // Text that only looks like an import is not one.
        #expect(Self.importedModules(in: #"let a = "x; import Network""#).isEmpty)
        #expect(Self.importedModules(in: "let a = \"\"\"\nimport Network\n\"\"\"").isEmpty)
        #expect(Self.importedModules(in: "// import Network").isEmpty)
        #expect(Self.importedModules(in: "let url = \"https://x\"; import MapKit") == ["MapKit"])
    }

    @Test func theDenyScanKnowsWhereANameStartsAndWhereACommentDoes() {
        #expect(Self.deniedAPIsUsed(in: "let x = footprint(1)").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let x = \"https://a\"; print(1)").contains("print("))
        #expect(Self.deniedAPIsUsed(in: "/* print( */ let ordinary = 1").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "@SceneStorage(\"k\") var x = 0").contains("@SceneStorage"))
    }

    @Test func theDenyListNamesEveryAPIG244AddedAndEachIsFoundInCode() {
        let added = [
            "UIPasteboard", "identifierForVendor", "@SceneStorage", "NSUbiquitousKeyValueStore", "URLRequest",
            "Data(contentsOf:", "NSLog(", "debugPrint(", "dump(",
        ]
        for api in added {
            #expect(Self.deniedAPIs.contains(api), "\(api) is not denied")
            #expect(Self.deniedAPIsUsed(in: "let x = \(api)").contains(api), "\(api) is not found")
        }
    }

    /// G2-65: reading or writing a file by URL, and handing the system a record of what the person is doing
    /// (Handoff, Spotlight and Siri suggestions), are as much a way out as the APIs above.
    @Test func theDenyListNamesFileReadsFileWritesAndUserActivities() {
        let added = ["String(contentsOf:", ".write(to:", "NSUserActivity", ".userActivity("]
        for api in added {
            #expect(Self.deniedAPIs.contains(api), "\(api) is not denied")
        }
        #expect(Self.deniedAPIsUsed(in: "let t = try String(contentsOf: url)").contains("String(contentsOf:"))
        #expect(Self.deniedAPIsUsed(in: "try data.write(to: url)").contains(".write(to:"))
        #expect(Self.deniedAPIsUsed(in: "let a = NSUserActivity(activityType: \"x\")").contains("NSUserActivity"))
        #expect(Self.deniedAPIsUsed(in: "Text(\"x\").userActivity(\"y\") { _ in }").contains(".userActivity("))
        // Near misses are not findings: a longer name, a comment, an unrelated call.
        #expect(Self.deniedAPIsUsed(in: "let t = NSString(contentsOf: url)").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let t = MyString(contentsOf: url)").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "// data.write(to: url) and NSUserActivity").isEmpty)
        // Strings are scanned like code, as for every other name (a denied name hidden in a string still counts).
        #expect(Self.deniedAPIsUsed(in: "let s = \"a.write(to: b)\"").contains(".write(to:"))
        #expect(Self.deniedAPIsUsed(in: "let x = output.write(1)").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let x = userActivityCount").isEmpty)
    }

    /// G2-67: the path-string and handle forms of file access are as much a way out as the URL forms above.
    @Test func theDenyListNamesPathStringFileAccessAndFileHandles() {
        let added = ["toFile:", "contentsOfFile:", "FileHandle"]
        for api in added {
            #expect(Self.deniedAPIs.contains(api), "\(api) is not denied")
        }
        #expect(Self.deniedAPIsUsed(in: "try text.write(toFile: path, atomically: true)").contains("toFile:"))
        #expect(Self.deniedAPIsUsed(in: "let t = try String(contentsOfFile: path)").contains("contentsOfFile:"))
        #expect(Self.deniedAPIsUsed(in: "let h = FileHandle(forReadingAtPath: path)").contains("FileHandle"))
        #expect(Self.deniedAPIsUsed(in: "let h = try FileHandle.standardError").contains("FileHandle"))
        // Near misses are not findings: a longer name, a comment, an unrelated call.
        #expect(Self.deniedAPIsUsed(in: "let x = photoFile: 1").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let t = discontentsOfFile: 1").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let h = MyFileHandle()").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "let h = fileHandle").isEmpty)
        #expect(Self.deniedAPIsUsed(in: "// FileHandle, toFile: and contentsOfFile:").isEmpty)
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
