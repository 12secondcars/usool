import Foundation
import Testing

/// Reads this package's own sources, so promises about what the code never calls are checked, not just stated.
enum PlatformSources {
    static let packageRoot: URL = {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { url.deleteLastPathComponent() }
        return url
    }()

    /// Code lines (no `//` comments, no blank lines) of every Swift file under `Sources/UsoolPlatform/<folder>`,
    /// keyed by the path from the package root. Adhan, vendored as is, lives in another target and is not read.
    static func codeLines(in folder: String = "") throws -> [String: [String]] {
        let root = packageRoot.appendingPathComponent("Sources/UsoolPlatform").appendingPathComponent(folder)
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" }
        var result: [String: [String]] = [:]
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            let lines = text.split(separator: "\n").compactMap { line -> String? in
                let code = line.components(separatedBy: "//")[0].trimmingCharacters(in: .whitespaces)
                return code.isEmpty ? nil : code
            }
            result[String(file.path.dropFirst(packageRoot.path.count))] = lines
        }
        return result
    }
}

@Suite("G1-15 privacy boundary")
struct PlatformBoundaryTests {
    @Test("No background location capability: nothing asks for Always or runs location in the background")
    func noBackgroundLocation() throws {
        let forbidden = [
            "requestAlwaysAuthorization", "allowsBackgroundLocationUpdates",
            "startMonitoringSignificantLocationChanges", "startMonitoringVisits", "CLBackgroundActivitySession",
            "startMonitoring(for", "CLMonitor", "authorization: .always", "showsBackgroundLocationIndicator",
        ]
        let sources = try PlatformSources.codeLines()
        #expect(sources.count >= 5)
        for (file, lines) in sources {
            for line in lines {
                for call in forbidden {
                    #expect(!line.contains(call), "\(file): \(line)")
                }
            }
        }
    }

    @Test("Location and heading code exposes no raw Core Location position in any public declaration")
    func noRawPositionsInPublicAPI() throws {
        let raw = ["CLLocation ", "CLLocation]", "CLLocation)", "CLLocation?", "CLLocationCoordinate2D", "CLHeading"]
        for folder in ["Location", "Heading"] {
            let sources = try PlatformSources.codeLines(in: folder)
            #expect(!sources.isEmpty)
            for (file, lines) in sources {
                for line in lines where line.contains("public") || line.contains("open ") {
                    #expect(!raw.contains { line.contains($0) }, "\(file): \(line)")
                }
            }
        }
    }

    @Test("G1-09 the notification scheduler never asks for notification permission (only the reminders prompt does)")
    func noNotificationAuthorization() throws {
        let sources = try PlatformSources.codeLines(in: "Notifications")
        #expect(sources.count >= 4)
        for (file, lines) in sources {
            for line in lines {
                #expect(!line.contains("requestAuthorization"), "\(file): \(line)")
                #expect(!line.contains("registerForRemoteNotifications"), "\(file): \(line)")
            }
        }
    }

    @Test("Only the When In Use request exists, and only one place calls it")
    func whenInUseOnly() throws {
        let calls = try PlatformSources.codeLines().flatMap { file, lines in
            lines.filter { $0.contains("manager.requestWhenInUseAuthorization()") }.map { "\(file): \($0)" }
        }
        #expect(calls.count == 1, "\(calls)")
    }
}
