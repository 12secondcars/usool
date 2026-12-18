import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// The Opening's reading order, gold run, focus, logo, loading bar and pattern (G2-49). The same suite as
/// `SplashDedicationTests`, kept in its own file to stay within the lint limits.
extension SplashDedicationTests {
    /// Measured, not assumed: the Opening's content on a 375 x 667 iPhone SE is taller than the screen, so it
    /// scrolls (H-39 (ag), decided 16 Dec 2026: Josh accepts it as is). The test pins the height, so a change to the
    /// Opening's layout or type that moves it fails here and is looked at, not found later.
    ///
    /// 697.33 pt since the dedication draws its own style (ADR 025 addendum, 17 Dec 2026): the frame's 31.5 pt line
    /// pitch in place of the table's 27.5 pt, on four lines, adds 4 x 4 = 16 pt to the 681.33 pt it was under the
    /// table.
    @Test func theContentHeightOnAnIPhoneSEIsMeasured() {
        let height = HostedSize.size(of: layout(minHeight: 0), width: SnapshotDevice.iPhoneSE.width).height
        #expect(height > Self.seHeight, "the content fits in \(height) pt: the Opening no longer scrolls on an SE")
        #expect(abs(height - 697.33) < 0.5, "the content is \(height) pt tall on an SE")
    }

    @Test func theArabicRunsAreReadInOrderBismillahThenThePhrase() {
        let probe = ViewProbe(real())
        #expect(probe.arabicTexts.count == 2)
        #expect(Self.sameScalars(probe.arabicTexts.first ?? "", Samples.openingBismillah))
        #expect(Self.sameScalars(probe.arabicTexts.last ?? "", Samples.openingSadaqahJariyah))
    }

    func marked(_ source: String) -> OpeningMarkedText {
        OpeningMarkedText(source, face: .dedication, color: SplashMetrics.onBlack, alignment: .center)
    }

    @Test func theDedicationsCharactersAreTheApprovedOnesAndOnlySadaqahIsGold() throws {
        let source = try Self.loadSource()
        let attributed = marked(Samples.openingDedication).attributed
        let approved = try #require(source.catalog["opening.dedication"]).replacingOccurrences(of: "**", with: "")
        #expect(Self.sameScalars(String(attributed.characters), approved))
        var goldRuns: [String] = []
        for run in attributed.runs where run.foregroundColor == SplashMetrics.gold {
            goldRuns.append(String(attributed[run.range].characters))
        }
        #expect(goldRuns == ["Sadaqah"])
        let others = attributed.runs.filter { $0.foregroundColor != SplashMetrics.gold }
        #expect(!others.isEmpty && others.allSatisfy { $0.foregroundColor == SplashMetrics.onBlack })
    }

    @Test func theGoldRunCheckSeesEveryGoldWord() {  // positive control
        let attributed = marked("A **word** and **another**").attributed
        let gold = attributed.runs.filter { $0.foregroundColor == SplashMetrics.gold }
            .map { String(attributed[$0.range].characters) }
        #expect(gold == ["word", "another"])
    }

    struct FocusHost: View {
        @AccessibilityFocusState var focused: Bool
        let make: (AccessibilityFocusState<Bool>.Binding) -> SplashDedication

        var body: some View { make($focused) }
    }

    @Test func theBeginButtonTakesAnAccessibilityFocusBindingWhenGivenOne() {
        let withBinding = ViewProbe(FocusHost { real(beginFocus: $0) })
        let without = ViewProbe(real())
        let focusModifiers = { (probe: ViewProbe) in
            probe.modifierDescriptions.filter { $0.contains("AccessibilityFocus") }.count
        }
        #expect(focusModifiers(withBinding) == focusModifiers(without) + 1)
        // The same, with its intent explicit: the modifier the Opening applies reads `OpeningFocus(binding: Optional(`
        // when a binding is passed and `OpeningFocus(binding: nil)` when none is.
        let described = { (probe: ViewProbe) in probe.modifierDescriptions.filter { $0.hasPrefix("OpeningFocus(") } }
        #expect(described(withBinding).count == 1)
        #expect(described(withBinding).allSatisfy { $0.contains("OpeningFocus(binding: Optional(") })
        #expect(described(without).count == 1)
        #expect(described(without).allSatisfy { $0.contains("OpeningFocus(binding: nil)") })
    }

    @Test func theLogoIgnoresInvertColors() {
        let mark = ViewProbe(OpeningMark())
        #expect(mark.modifierDescriptions.contains { $0.contains("AccessibilityIgnoresInvertColors") })
    }

    // The bar is the frame's: a 40% segment sliding across the track (no progress input). Under Reduce Motion it is a
    // still 40% fill at the left.

    @Test func theSegmentIsFortyPercentOfTheTrack() {
        #expect(OpeningLoadingBar.segmentWidth == SplashMetrics.barWidth * 0.4)
        #expect(SplashMetrics.stillFill == 0.4)
    }

    @Test func theSegmentSlidesFromOneSegmentLeftOfTheTrackToTwoAndAHalfRightLikeTheFrame() {
        let segment = OpeningLoadingBar.segmentWidth
        #expect(OpeningLoadingBar.segmentOffset(phase: 0, reduceMotion: false) == -segment)
        #expect(OpeningLoadingBar.segmentOffset(phase: 1, reduceMotion: false) == segment * 2.5)
        let middle = OpeningLoadingBar.segmentOffset(phase: 0.5, reduceMotion: false)
        #expect(abs(middle - segment * 0.75) < 0.0001)
        #expect(OpeningLoadingBar.segmentOffset(phase: -3, reduceMotion: false) == -segment)
        #expect(OpeningLoadingBar.segmentOffset(phase: 9, reduceMotion: false) == segment * 2.5)
    }

    @Test func withReduceMotionTheSegmentStaysAtTheLeftAndNothingAnimates() {
        for phase in [0.0, 0.3, 1.0] {
            #expect(OpeningLoadingBar.segmentOffset(phase: phase, reduceMotion: true) == 0)
        }
        #expect(OpeningLoadingBar.animation(reduceMotion: true) == nil)
        #expect(OpeningLoadingBar.animation(reduceMotion: false) != nil)
    }

    @Test func theStillBarShowsTheSegmentAndTheMovingBarStartsOutOfSight() {
        let still = SnapshotRenderer.render(OpeningLoadingBar(label: "x", reduceMotion: true))
        let moving = SnapshotRenderer.render(OpeningLoadingBar(label: "x", reduceMotion: false))
        #expect(still != nil && moving != nil)
        #expect(still != moving)  // at phase 0 the sliding segment is still outside the track
    }

    /// The columns, in points from the track's left edge, where the render has a green (not grey) pixel.
    func greenSpan(phase: Double) -> ClosedRange<Double>? {
        let bar = OpeningLoadingBar(label: "x", reduceMotion: false, phase: phase)
            .frame(width: SplashMetrics.barWidth, alignment: .leading)
        guard let image = pixels(SnapshotRenderer.render(bar, background: .black)) else { return nil }
        let scale = Double(image.width) / Double(SnapshotDevice.iPhone17.width)
        let trackLeft = (Double(SnapshotDevice.iPhone17.width) - Double(SplashMetrics.barWidth)) / 2 * scale
        var columns: [Int] = []
        for row in 0..<image.height {
            for column in 0..<image.width {
                let offset = (row * image.width + column) * 4
                let red = Int(image.bytes[offset])
                let green = Int(image.bytes[offset + 1])
                let blue = Int(image.bytes[offset + 2])
                if green > red + 40 && green > blue + 40 { columns.append(column) }
            }
        }
        guard let first = columns.min(), let last = columns.max() else { return nil }
        return ((Double(first) - trackLeft) / scale)...((Double(last + 1) - trackLeft) / scale)
    }

    @Test func atHalfwayTheGreenSpansThirtySixToEightyFourPoints() throws {
        let span = try #require(greenSpan(phase: 0.5))
        #expect(abs(span.lowerBound - 36) < 1.0, "from \(span.lowerBound)")
        #expect(abs(span.upperBound - 84) < 1.0, "to \(span.upperBound)")
    }

    @Test func atTheStartTheGreenIsOutOfSightAndAtTheEndItHasLeft() {
        #expect(greenSpan(phase: 0) == nil)
        #expect(greenSpan(phase: 1) == nil)
    }

    @Test func theMovingBarRepeatsTheFramesCurveAndDuration() {
        let frames = Animation.easeInOut(duration: 1.4).repeatForever(autoreverses: false)
        #expect(OpeningLoadingBar.animation(reduceMotion: false) == frames)
        #expect(OpeningLoadingBar.animation(reduceMotion: false) != Animation.easeInOut(duration: 1.0)
            .repeatForever(autoreverses: false))
        #expect(OpeningLoadingBar.animation(reduceMotion: false) != Animation.linear(duration: 1.4)
            .repeatForever(autoreverses: false))
    }

    @Test func theFocusModifierSitsOnTheBeginButtonAndOnNothingElse() {
        for firstTime in [true, false] {
            let names = ViewProbe(real(firstTime: firstTime)).typeCounts
            let focused = names.filter {
                $0.key.hasPrefix("SwiftUI.ModifiedContent<") && $0.key.hasSuffix("OpeningFocus>")
            }
            #expect(focused.count == 1, "firstTime \(firstTime)")
            // The exact type: the focus modifier directly on the begin button, not merely somewhere beneath it.
            let exact = "SwiftUI.ModifiedContent<UsoolUI.VerbatimPillButton, UsoolUI.OpeningFocus>"
            #expect(focused.keys.allSatisfy { $0 == exact }, "\(focused.keys)")
            #expect(focused.values.reduce(0, +) == 1)
        }
    }

    @Test func theOpeningHasNoProgressInput() {
        let labels = Mirror(reflecting: real()).children.compactMap(\.label)
        #expect(!labels.contains { $0.localizedCaseInsensitiveContains("progress") })
    }

    // The pattern is centred on the logo at every width

    func pixels(_ data: Data?) -> PixelGrid? {
        guard let data, let image = UIImage(data: data)?.cgImage else { return nil }
        let width = image.width, height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return PixelGrid(width: width, height: height, bytes: bytes)
    }

    func mirrorCheck(_ view: some View, device: SnapshotDevice) -> (symmetric: Bool, drawn: Bool) {
        guard let image = pixels(SnapshotRenderer.render(view, device: device, background: .black)) else {
            return (false, false)
        }
        var drawn = false
        var differing = 0
        for row in 0..<image.height {
            for column in 0..<image.width / 2 {
                let left = (row * image.width + column) * 4
                let right = (row * image.width + (image.width - 1 - column)) * 4
                if image.bytes[left] > 8 { drawn = true }
                // Anti-aliasing of the turned square differs a little between its two halves; a shifted pattern
                // differs a lot, along every stroke.
                if (0..<3).contains(where: { abs(Int(image.bytes[left + $0]) - Int(image.bytes[right + $0])) > 12 }) {
                    differing += 1
                }
            }
        }
        let share = Double(differing) / Double(image.width * image.height / 2)
        let symmetric = share < 0.01  // a pattern 6 pt off centre measures about 3%, a centred one under 0.4%
        return (symmetric, drawn)
    }

    @Test func thePatternIsCentredOnTheLogoAtEveryWidth() {
        for device in SnapshotDevice.allCases {
            let layer = OpeningPatternLayer().frame(height: 700, alignment: .top).background(Color.black)
            let result = mirrorCheck(layer, device: device)
            #expect(result.drawn, "\(device)")
            #expect(result.symmetric, "\(device)")
        }
    }

    @Test func theSymmetryCheckSeesAPatternThatIsOffCentre() {  // positive control
        let off = OpeningPatternLayer().offset(x: -15)
            .frame(height: 700, alignment: .top).background(Color.black)
        #expect(mirrorCheck(off, device: .iPhone17).symmetric == false)
    }

    struct PixelGrid {
        let width: Int
        let height: Int
        let bytes: [UInt8]
    }
}
