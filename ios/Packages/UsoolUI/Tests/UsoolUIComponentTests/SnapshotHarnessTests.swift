import SwiftUI
import Testing
import UIKit
import UsoolDesign

private struct SampleView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assalamu alaykum")
                .font(UsoolFont.titleL)
                .foregroundStyle(UsoolColor.Text.primary)
            Text("A short line that is long enough to wrap when the text size grows to the accessibility sizes.")
                .font(UsoolFont.body)
                .foregroundStyle(UsoolColor.Text.body)
            RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous)
                .fill(UsoolColor.Green.s700)
                .frame(height: 24)
        }
        .padding(20)
    }
}

private func solidPNG(side: Int, blackPixels: Int) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
        UIColor.white.setFill()
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        UIColor.black.setFill()
        for index in 0..<blackPixels {
            context.fill(CGRect(x: index % side, y: index / side, width: 1, height: 1))
        }
    }
    return image.pngData() ?? Data()
}

@MainActor
private func pixels(
    _ view: some View, device: SnapshotDevice = .iPhone17, textSize: SnapshotTextSize = .standard
) throws -> SnapshotPixels {
    let png = try #require(SnapshotRenderer.render(view, device: device, textSize: textSize))
    return try #require(SnapshotPixels(pngData: png))
}

@MainActor
@Suite("Snapshot harness")
struct SnapshotHarnessTests {
    @Test func sampleViewMatchesItsBaselineAtDefaultAndAX3() {
        assertSnapshot(of: SampleView(), name: "harness_sample")
    }

    @Test func sampleViewOnTheSmallPhoneMatchesItsBaseline() {
        assertSnapshot(of: SampleView(), name: "harness_sample", sizes: [.standard], devices: [.iPhoneSE])
    }

    @Test func theSameViewRendersIdenticallyTwice() throws {
        let firstPixels = try pixels(SampleView())
        let secondPixels = try pixels(SampleView())
        #expect(firstPixels.differingShare(from: secondPixels, channelTolerance: 0) == 0)
        #expect(firstPixels.bytes == secondPixels.bytes)
    }

    @Test func rendersAtScaleThreeAndTheDeviceWidth() throws {
        let wide = try pixels(SampleView())
        let narrow = try pixels(SampleView(), device: .iPhoneSE)
        #expect(wide.width == 402 * 3)
        #expect(narrow.width == 375 * 3)
    }

    @Test func accessibilityTextSizeChangesTheRendering() throws {
        let standard = try pixels(SampleView())
        let large = try pixels(SampleView(), textSize: .ax3)
        #expect(large.height > standard.height)
    }

    @Test func aMissingBaselineIsReportedNotCreated() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/missing.png")
        let png = try #require(SnapshotRenderer.render(SampleView()))
        #expect(SnapshotComparison.verify(rendered: png, baseline: url, record: false) == .missingBaseline(url))
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func recordingWritesTheBaselineAndTheNextRunMatches() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/recorded.png")
        let png = try #require(SnapshotRenderer.render(SampleView()))
        #expect(SnapshotComparison.verify(rendered: png, baseline: url, record: true) == .recorded(url))
        #expect(SnapshotComparison.verify(rendered: png, baseline: url, record: false) == .matched)
    }

    @Test func aDifferentViewIsAMismatch() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/base.png")
        let png = try #require(SnapshotRenderer.render(SampleView()))
        _ = SnapshotComparison.verify(rendered: png, baseline: url, record: true)
        let other = try #require(SnapshotRenderer.render(Text("Different").font(UsoolFont.display)))
        guard case .mismatch = SnapshotComparison.verify(rendered: other, baseline: url, record: false) else {
            Issue.record("expected a mismatch")
            return
        }
    }

    @Test func toleranceIsPointOnePercentOfPixels() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/tol.png")
        _ = SnapshotComparison.verify(rendered: solidPNG(side: 100, blackPixels: 0), baseline: url, record: true)
        // 10 000 pixels: 5 differing is 0.05% (passes), 20 is 0.2% (fails).
        let nearlyEqual = solidPNG(side: 100, blackPixels: 5)
        #expect(SnapshotComparison.verify(rendered: nearlyEqual, baseline: url, record: false) == .matched)
        guard case .mismatch(let share) = SnapshotComparison.verify(
            rendered: solidPNG(side: 100, blackPixels: 20), baseline: url, record: false
        ) else {
            Issue.record("expected a mismatch at 0.2%")
            return
        }
        #expect(abs(share - 0.002) < 0.0001)
        #expect(SnapshotSettings.tolerance == 0.001)
    }

    @Test func aDifferentSizeIsAMismatch() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/size.png")
        _ = SnapshotComparison.verify(rendered: solidPNG(side: 100, blackPixels: 0), baseline: url, record: true)
        guard case .mismatch(let share) = SnapshotComparison.verify(
            rendered: solidPNG(side: 101, blackPixels: 0), baseline: url, record: false
        ) else {
            Issue.record("expected a mismatch")
            return
        }
        #expect(share == 1)
    }

    @Test func baselinePathSitsBesideTheTestFile() {
        let url = snapshotBaselineURL(name: "usoolbutton_primary_default", filePath: "/x/Tests/UsoolButtonTests.swift")
        #expect(url.path == "/x/Tests/__Snapshots__/UsoolButtonTests/usoolbutton_primary_default.png")
    }
}
