import SwiftUI
import Testing
import UIKit
import UsoolUI

// The same harness the UsoolUI component tests use (no third-party package, ADR 012), reduced to what the lesson
// snapshots need: iPhone 17 width, light appearance, default and AX3 text sizes.

enum SnapshotTextSize: String {
    case standard = "_default"
    case ax3 = "_ax3"

    var dynamicType: DynamicTypeSize { self == .standard ? .large : .accessibility3 }
}

enum SnapshotSettings {
    /// Lessons are tall; 1x keeps the baselines small enough to review and to stay under the GPU texture limit.
    static let scale: CGFloat = 1
    static let width: CGFloat = 402
    static let tolerance = 0.001
    static let channelTolerance = 2
    static let locale = Locale(identifier: "en_CA")
    /// `TEST_RUNNER_SNAPSHOT_RECORD=1` records. Nothing else does.
    static var isRecording: Bool { ProcessInfo.processInfo.environment["SNAPSHOT_RECORD"] == "1" }
}

@MainActor
enum SnapshotRenderer {
    static func render(
        _ view: some View, textSize: SnapshotTextSize = .standard, isOpaque: Bool = true
    ) -> Data? {
        UsoolFonts.register()
        let framed = view
            .frame(width: SnapshotSettings.width)
            .background(UsoolColor.Surface.canvas)
            .environment(\.dynamicTypeSize, textSize.dynamicType)
            .environment(\.locale, SnapshotSettings.locale)
            .environment(\.layoutDirection, .leftToRight)
            .environment(\.colorScheme, .light)
            .environment(\.legibilityWeight, .regular)
            .transaction { $0.disablesAnimations = true }
        let renderer = ImageRenderer(content: framed)
        renderer.scale = SnapshotSettings.scale
        renderer.proposedSize = ProposedViewSize(width: SnapshotSettings.width, height: nil)
        renderer.isOpaque = isOpaque
        return renderer.uiImage?.pngData()
    }

    /// The size a view lays out to at the standard width, or nil when it drew nothing.
    static func laidOutSize(of view: some View) -> CGSize? {
        UsoolFonts.register()
        let renderer = ImageRenderer(content: view.frame(width: SnapshotSettings.width))
        renderer.proposedSize = ProposedViewSize(width: SnapshotSettings.width, height: nil)
        return renderer.uiImage?.size
    }
}

func snapshotBaselineURL(name: String, filePath: String) -> URL {
    let file = URL(fileURLWithPath: filePath)
    return file.deletingLastPathComponent()
        .appendingPathComponent("__Snapshots__", isDirectory: true)
        .appendingPathComponent(file.deletingPathExtension().lastPathComponent, isDirectory: true)
        .appendingPathComponent("\(name).png")
}

/// A missing baseline fails. With `SNAPSHOT_RECORD=1` the baseline is written and the test still fails
/// ("recorded, re-run"), so CI can never record silently.
@MainActor
func assertSnapshot(
    of view: @autoclosure () -> some View,
    name: String,
    size: SnapshotTextSize = .standard,
    filePath: String = #filePath,
    sourceLocation: SourceLocation = #_sourceLocation
) {
    let fileName = "\(name)\(size.rawValue)"
    guard let png = SnapshotRenderer.render(view(), textSize: size) else {
        Issue.record("\(fileName): the view did not render", sourceLocation: sourceLocation)
        return
    }
    // The background must cover the whole image: no uncovered band at an edge (see `FrameCoverage`).
    let coverage = FrameCoverage.measure(view(), textSize: size, sourceLocation: sourceLocation)
    if let coverage, !coverage.isCovered {
        Issue.record(
            "\(fileName): the background does not cover the rendered image, \(coverage.description)",
            sourceLocation: sourceLocation
        )
    }
    let baseline = snapshotBaselineURL(name: fileName, filePath: filePath)
    switch SnapshotComparison.verify(rendered: png, baseline: baseline, record: SnapshotSettings.isRecording) {
    case .matched:
        break
    case .recorded(let url):
        Issue.record(
            "\(fileName): recorded \(url.path). Re-run without SNAPSHOT_RECORD.", sourceLocation: sourceLocation
        )
    case .missingBaseline(let url):
        Issue.record("\(fileName): no baseline at \(url.path).", sourceLocation: sourceLocation)
    case .unreadable(let message):
        Issue.record("\(fileName): \(message)", sourceLocation: sourceLocation)
    case .mismatch(let share):
        let actual = FileManager.default.temporaryDirectory.appendingPathComponent("\(fileName).actual.png")
        try? png.write(to: actual)
        let percent = (share * 10000).rounded() / 100
        Issue.record(
            "\(fileName): \(percent)% of pixels differ (limit 0.1%). Actual image: \(actual.path)",
            sourceLocation: sourceLocation
        )
    }
}
