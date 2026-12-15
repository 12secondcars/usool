import Foundation
import UsoolDesign
@testable import UsoolUI

/// One step of a lesson file in `content/lessons`, read at test time, so a title a test measures is a real one and is
/// never typed in a test.
struct ContentStep {
    enum DrawnBy { case stepCard, prayerStep }

    let lesson: String
    let template: String
    let title: String
    let count: String?
    let tag: String?
    let posture: String?
    let label: String?

    /// The renderer's own rule, `LessonBlockView.stepView` in UsoolFeatures: a step is a `PrayerStep` when the
    /// lesson's template is `prayerSteps` (the prayer treatment) and the step has a posture the app knows
    /// (`PrayerPosture(contentValue:)`, as `BlockPresentation.Step` maps it) and a label. Every other step is a
    /// `StepCard`. A change to that rule must change this one.
    var drawnBy: DrawnBy {
        if template == "prayerSteps", let posture, PrayerPosture(contentValue: posture) != nil, label != nil {
            return .prayerStep
        }
        return .stepCard
    }

    /// `StepCard.isCompact`: neither a count nor a level tag.
    var isCompactCard: Bool { count == nil && tag == nil }

    var words: [String] { title.split(separator: " ").map(String.init) }
}

enum ContentSteps {
    static var lessonsFolder: URL {
        var root = URL(fileURLWithPath: #filePath)
        // file, SnapshotSupport, UsoolUIComponentTests, Tests, UsoolUI, Packages, ios: up to the repository root
        for _ in 0..<7 { root.deleteLastPathComponent() }
        return root.appendingPathComponent("content/lessons")
    }

    private static func unquoted(_ value: String) -> String {
        guard value.count >= 2, value.hasPrefix("'"), value.hasSuffix("'") else { return value }
        return String(value.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
    }

    static func all() throws -> [ContentStep] {
        let folder = lessonsFolder
        var steps: [ContentStep] = []
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        for file in files where file.hasSuffix(".md") {
            let text = try String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8)
            steps += parse(text, lesson: String(file.dropLast(3)))
        }
        return steps
    }

    private static let keys = ["title", "count", "tag", "posture", "label"]

    /// The steps of one lesson file: the `template` from the front matter, then each `:::steps` block.
    private static func parse(_ text: String, lesson: String) -> [ContentStep] {
        var steps: [ContentStep] = []
        var template = ""
        var inFrontMatter = false
        var inSteps = false
        var fields: [String: String] = [:]
        func flush() {
            if let title = fields["title"] {
                steps.append(
                    ContentStep(
                        lesson: lesson, template: template, title: title, count: fields["count"],
                        tag: fields["tag"], posture: fields["posture"], label: fields["label"]
                    )
                )
            }
            fields = [:]
        }
        for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            if index == 0, line == "---" { inFrontMatter = true; continue }
            if inFrontMatter {
                if line == "---" { inFrontMatter = false }
                if line.hasPrefix("template: ") { template = String(line.dropFirst(10)) }
                continue
            }
            if line.hasPrefix(":::steps") { inSteps = true; continue }
            if inSteps, line.hasPrefix(":::") { flush(); inSteps = false; continue }
            guard inSteps else { continue }
            if line.hasPrefix("- n:") { flush() }
            for key in keys where line.hasPrefix("  \(key): ") {
                fields[key] = unquoted(String(line.dropFirst(key.count + 4)))
            }
        }
        return steps
    }
}
