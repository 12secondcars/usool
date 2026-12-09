import Foundation
@testable import UsoolDomain

/// Stage membership and Essential flags as plain ids (UsoolDomain never imports content). `PathStagesFixtureTests`
/// checks these values against `content/stages.yaml` and the lessons' front matter, so they cannot drift.
enum PathStagesFixture {
    static let lessonIdsByStage: [(stage: String, lessons: [String])] = [
        ("1", ["1.1", "1.2", "1.3", "1.4"]),
        ("2", ["2.1", "2.2", "2.3", "2.4", "2.5", "2.6", "2.7", "2.8"]),
        ("3", ["3.1", "3.2", "3.3", "3.4", "3.5", "3.6", "3.7", "3.8", "3.9", "3.10", "3.11", "3.12", "3.13"]),
        ("4", ["4.1", "4.2", "4.3", "4.4", "4.5"]),
        ("5", ["5.1", "5.2", "5.3", "5.4", "5.5", "5.6", "5.7"]),
        ("6", ["6.1", "6.2", "6.3", "6.4"]),
        ("7", ["7.1", "7.2", "7.3", "7.4", "7.5", "7.6", "7.7", "7.8"]),
    ]

    /// The 12 Essential lessons (docs/09 §1.1, `essential: true` in content/lessons).
    static let essentials: Set<String> = [
        "1.3", "2.1", "2.2", "3.2", "3.3", "3.4", "3.5", "3.7", "5.7", "6.2", "7.2", "7.5",
    ]

    static var stages: [PathProgress.Stage] {
        lessonIdsByStage.map { stage, lessons in
            PathProgress.Stage(
                id: stage,
                lessons: lessons.map { PathProgress.Lesson(id: $0, isEssential: essentials.contains($0)) }
            )
        }
    }

    static var pathOrder: [String] { lessonIdsByStage.flatMap(\.lessons) }

    static func statuses(_ ids: [String], _ status: PathProgress.LessonStatus) -> [String: PathProgress.LessonStatus] {
        Dictionary(uniqueKeysWithValues: ids.map { ($0, status) })
    }

    // MARK: Reading the real content (tests only)

    /// The repository root, found from this file's path (works under `swift test` and the iOS simulator).
    static let repoRoot: URL = {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<7 { url.deleteLastPathComponent() }
        return url
    }()

    static func contentText(_ relativePath: String) throws -> String {
        try String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)
    }

    /// Stage ids and their lesson ids, in order, from `content/stages.yaml` (stops at the `pending:` list).
    static func stagesFromContent() throws -> [(stage: String, lessons: [String])] {
        var result: [(stage: String, lessons: [String])] = []
        for line in try contentText("content/stages.yaml").split(separator: "\n", omittingEmptySubsequences: false) {
            if line == "pending:" { break }
            if let stage = line.wholeMatch(of: /- id: '(\d+)'/) {
                result.append((String(stage.1), []))
            } else if let lesson = line.wholeMatch(of: /\ {2}- '(\d+\.\d+)'/), !result.isEmpty {
                result[result.count - 1].lessons.append(String(lesson.1))
            }
        }
        return result
    }

    /// Ids of lesson files whose front matter says `essential: true`.
    static func essentialsFromContent() throws -> (essential: Set<String>, files: Set<String>) {
        let folder = repoRoot.appendingPathComponent("content/lessons")
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".md") }
        var essential: Set<String> = []
        var files: Set<String> = []
        for name in names {
            let id = String(name.dropLast(3))
            files.insert(id)
            let text = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
            let frontMatter = text.split(separator: "---", maxSplits: 2, omittingEmptySubsequences: true).first ?? ""
            if frontMatter.split(separator: "\n").contains("essential: true") { essential.insert(id) }
        }
        return (essential, files)
    }
}
