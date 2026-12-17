import SwiftUI
import Testing

/// Baseline location: `__Snapshots__/<TestFile>/<name>.png` beside the test file (read from `#filePath`).
func snapshotBaselineURL(name: String, filePath: String) -> URL {
    let file = URL(fileURLWithPath: filePath)
    return file.deletingLastPathComponent()
        .appendingPathComponent("__Snapshots__", isDirectory: true)
        .appendingPathComponent(file.deletingPathExtension().lastPathComponent, isDirectory: true)
        .appendingPathComponent("\(name).png")
}

/// Renders `view` at each text size on each device and compares it to its baseline.
/// A missing baseline fails. With `SNAPSHOT_RECORD=1` the baseline is written and the test still fails
/// ("recorded, re-run"), so CI can never record silently.
@MainActor
func assertSnapshot(
    of view: @autoclosure () -> some View,
    name: String,
    sizes: [SnapshotTextSize] = [.standard, .ax3],
    devices: [SnapshotDevice] = [.iPhone17],
    filePath: String = #filePath,
    sourceLocation: SourceLocation = #_sourceLocation
) {
    for device in devices {
        for size in sizes {
            let fileName = "\(name)\(size.rawValue)\(device.rawValue)"
            guard let png = SnapshotRenderer.render(view(), device: device, textSize: size) else {
                Issue.record("\(fileName): the view did not render", sourceLocation: sourceLocation)
                continue
            }
            // The background must cover the whole image: no uncovered band at an edge (see `FrameCoverage`).
            if let coverage = FrameCoverage.measure(
                view(), device: device, textSize: size, sourceLocation: sourceLocation
            ), !coverage.isCovered {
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
                    "\(fileName): recorded \(url.path). Re-run without SNAPSHOT_RECORD.",
                    sourceLocation: sourceLocation
                )
            case .missingBaseline(let url):
                Issue.record(
                    "\(fileName): no baseline at \(url.path). Record with `make snapshots RECORD=1`.",
                    sourceLocation: sourceLocation
                )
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
    }
}
