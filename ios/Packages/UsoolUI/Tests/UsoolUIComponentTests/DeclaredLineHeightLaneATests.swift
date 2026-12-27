import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-66. ADR 025 rule B for lane A: text whose frame (or an ancestor) declares a line height sits at the type
/// table's pitch, `lineHeight × size`; labels keep the font's own line. Each test measures one component with a
/// wrapped instance (the distance between two baselines: four lines minus three, so padding, borders and a row's
/// minimum height cancel).
///
/// Frames: the quiz prompt `Quiz.dc.html:39` (1.3), the why `:57` (1.55), the result message `:75` (1.55), the
/// lesson row title `Path.dc.html:67` (1.3), the stage's about text `Path.dc.html:51` (1.5). The settings footer is
/// a NEW component, so ADR 025's clarification applies: multi-line prose takes the table. The table holds where a
/// frame says a different value (ADR 025 B7).
@MainActor
@Suite("Lane A declared line height")
struct DeclaredLineHeightLaneATests {
    /// SwiftUI sets each line's height on the device pixel (1/3 pt at 3x), so a declared pitch lands within one pixel
    /// of the table's value. The bound is that pixel (0.34 pt). For `titleM` the font's own line differs from the
    /// table by 0.17 pt at the default size, less than the bound, so there the bound alone cannot tell them apart (the
    /// "nearer the table than the font" check below skips sizes closer than one pixel); it can at the sizes where the
    /// two are further apart (0.4 pt at AX3, red run, 17 Dec 2026).
    private static let tolerance: CGFloat = 1 / SnapshotSettings.scale + 0.01
    private static let phone: CGFloat = 375

    private static let uiTextStyles: [Font.TextStyle: UIFont.TextStyle] = [
        .largeTitle: .largeTitle, .title: .title1, .title2: .title2, .title3: .title3, .headline: .headline,
        .body: .body, .callout: .callout, .subheadline: .subheadline, .footnote: .footnote, .caption: .caption1,
    ]

    private static func category(_ size: SnapshotTextSize) -> UIContentSizeCategory {
        size == .standard ? .large : .accessibilityExtraLarge
    }

    /// The table's pitch for a style at a text size, from UIKit's own scaling table.
    private static func tablePitch(_ style: UsoolFont.Style, at size: SnapshotTextSize) -> CGFloat {
        let scaled = UIFontMetrics(forTextStyle: uiTextStyles[style.relativeTo] ?? .body).scaledValue(
            for: style.size, compatibleWith: UITraitCollection(preferredContentSizeCategory: category(size))
        )
        return style.lineHeight * scaled
    }

    private static func pitch<V: View>(_ make: (String) -> V, at size: SnapshotTextSize) -> CGFloat {
        fittedSize(of: make("A\nA\nA\nA"), width: phone, textSize: size).height
            - fittedSize(of: make("A\nA\nA"), width: phone, textSize: size).height
    }

    private static let sizes: [SnapshotTextSize] = [.standard, .ax3]

    private func expectTable<V: View>(
        _ name: String, _ style: UsoolFont.Style, _ make: (String) -> V,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        var told = 0
        for size in Self.sizes {
            let measured = Self.pitch(make, at: size)
            let expected = Self.tablePitch(style, at: size)
            #expect(
                abs(measured - expected) <= Self.tolerance,
                "\(name) at \(size.dynamicType): \(measured) pt between baselines, the table's \(style) is \(expected)",
                sourceLocation: sourceLocation
            )
            // Closer to the table than to the font's own line. The tolerance alone is only 0.06 pt tighter than the
            // gap between the two for the quiz prompt at AX3, so this is what says the table was applied. It holds
            // where the two are further apart than one device pixel; closer than that, SwiftUI's rounding to the
            // pixel makes them the same number (the prompt at the default size: 27.5 pt and the font's 27.67 are both
            // 27.67 on screen) and nothing could tell them apart.
            let natural = Self.pitch({ UsoolText(verbatim: $0, style: style) }, at: size)
            guard abs(natural - expected) > 1 / SnapshotSettings.scale else { continue }
            told += 1
            #expect(
                abs(measured - expected) < abs(measured - natural),
                "\(name) at \(size.dynamicType): \(measured) pt is nearer the font's \(natural) than \(expected)",
                sourceLocation: sourceLocation
            )
        }
        #expect(told > 0, "\(name): at no size is the table apart from the font's line", sourceLocation: sourceLocation)
    }

    private func expectNatural<V: View>(
        _ name: String, _ style: UsoolFont.Style, weight: UsoolFonts.SansWeight? = nil, _ make: (String) -> V,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        for size in Self.sizes {
            let measured = Self.pitch(make, at: size)
            let label = Self.pitch({ UsoolText(verbatim: $0, style: style, weight: weight) }, at: size)
            #expect(
                abs(measured - label) <= 0.05,
                "\(name) at \(size.dynamicType): \(measured) pt, a label in \(style) is \(label)",
                sourceLocation: sourceLocation
            )
            #expect(
                abs(measured - Self.tablePitch(style, at: size)) > Self.tolerance,
                "\(name): the control is only worth something while natural differs from the table",
                sourceLocation: sourceLocation
            )
        }
    }

    // MARK: Declared

    @Test func theQuizPromptSitsAtTheTablesTitleMPitch() {
        expectTable("prompt", .titleM) {
            QuizQuestion(topic: "T", prompt: $0, options: ["a"], onSelect: { _ in })
        }
    }

    @Test func theWhySitsAtTheTablesBodySPitch() {
        expectTable("why", .bodyS) { QuizVerdict(verdict: "V", why: $0) }
    }

    @Test func theWhyTheWordFitTestsMeasureIsTheDeclaredOne() {
        expectTable("whyText", .bodyS) { QuizVerdict.whyText($0) }
    }

    @Test func theResultMessageSitsAtTheTablesBodyPitch() {
        expectTable("message", .body) { ResultMessage(text: $0) }
    }

    @Test func aLessonRowTitleSitsAtTheTablesBodySPitch() {
        expectTable("row title", .bodyS) {
            LessonRow(title: $0, position: 1, of: 1, state: .notStarted, action: {})
        }
    }

    @Test func theStageAboutTextSitsAtTheTablesCaptionPitch() {
        expectTable("about", .caption) {
            StageAccordion(
                number: 1, badge: .partial, dimensionLabel: "D", title: "T", doneCount: 0, lessonCount: 1, about: $0,
                isExpanded: true, onExpandedChange: { _ in }, lessons: { EmptyView() }
            )
        }
    }

    @Test func aSettingsFooterSitsAtTheTablesCaptionPitch() {
        expectTable("footer", .caption) {
            SettingsList(sections: [
                SettingsSection(
                    id: "s", footer: $0,
                    rows: [SettingsRow(id: "r", title: "R", kind: .navigation(value: nil, action: {}))]
                ),
            ])
        }
    }

    // MARK: Labels stay natural

    @Test func anAnswerOptionKeepsTheFontsOwnLine() {
        expectNatural("option", .body, weight: .semibold) { AnswerOption(text: $0, state: .idle, action: {}) }
    }

    @Test func theVerdictWordKeepsTheFontsOwnLine() {
        expectNatural("verdict", .bodyS, weight: .extrabold) { QuizVerdict(verdict: $0, why: "W") }
    }

    @Test func aSettingsRowTitleKeepsTheFontsOwnLine() {
        expectNatural("row title", .body, weight: .semibold) {
            SettingsList(sections: [
                SettingsSection(
                    id: "s", rows: [SettingsRow(id: "r", title: $0, kind: .navigation(value: nil, action: {}))]
                ),
            ])
        }
    }

    // MARK: Snapshots of declared text are covered to the last pixel

    /// An exact line height is not a whole number of device pixels (13 pt at 1.5 is 19.5 pt), so a page's laid-out
    /// height can land a fraction of a pixel under the image's: the image gets one more row than the background
    /// covers, and the opaque render paints it black. The settings list at the default size, and the one-right result
    /// card at AX3, did this on 17 Dec 2026 (bottom 1).
    @Test func aPageOfDeclaredTextIsCoveredToItsLastPixel() throws {
        let list = SettingsList(sections: SettingsList.sampleSections)
            .environment(\.settingsStaticSwitch, true)
            .padding(UsoolSpace.scale[10])
        for device in [SnapshotDevice.iPhone17, .iPhoneSE] {
            let coverage = try #require(FrameCoverage.measure(list, device: device, textSize: .standard))
            #expect(coverage.isCovered, "\(device): \(coverage.description)")
        }
    }
}
