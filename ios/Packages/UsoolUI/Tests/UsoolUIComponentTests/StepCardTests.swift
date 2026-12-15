import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("StepCard")
struct StepCardTests {
    private let body = "What to do in this step, in a sentence or two."

    private var gallery: some View {
        VStack(spacing: 12) {
            StepCard(number: 1, title: "Step title", count: "Once", level: .essential, text: body)
            StepCard(number: 2, title: "Step title", count: "3 times", level: .recommended, text: body)
            StepCard(number: 5, title: "A short step title", text: body)
        }
        .padding(20)
    }

    @Test func everyVariantAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "stepcard_variants")
    }

    @Test func longContentWrapsWithoutClippingAtAX5() {
        let card = StepCard(
            number: 6, title: "A step with a longer title", count: "3 times", level: .essential,
            text: "What to do in this step, written long enough that it wraps over many lines at the largest size."
        )
        assertSnapshot(of: card.padding(20), name: "stepcard_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("A11Y-3 the tag always has text, Essential or Recommended")
    func everyLevelHasALabel() {
        #expect(StepLevel.essential.label == "Essential")
        #expect(StepLevel.recommended.label == "Recommended")
        for level in StepLevel.allCases {
            #expect(!level.label.isEmpty)
        }
    }

    @Test func essentialIsGreenAndRecommendedIsGold() {
        #expect(StepLevel.essential.tagVariant == .essential)
        #expect(StepLevel.recommended.tagVariant == .recommended)
    }

    @Test func compactWhenThereIsNeitherACountNorALevel() {
        #expect(StepCard(number: 1, title: "t", text: "b").isCompact)
        #expect(!StepCard(number: 1, title: "t", count: "Once", text: "b").isCompact)
        #expect(!StepCard(number: 1, title: "t", level: .essential, text: "b").isCompact)
    }

    @Test("A11Y-3 the number badge reads as a step number")
    func numberLabel() {
        #expect(StepCard(number: 7, title: "t", text: "b").numberLabel == "Step 7")
    }

    // MARK: Words stay whole at accessibility sizes (03 §8)

    /// A step as the content file writes it.
    private struct ContentStep {
        let title: String
        let count: String?
    }

    /// Every step of every `:::steps` block in `content/lessons`, read from the files at test time, so the title a
    /// test uses is a real one and is never typed here.
    private static func contentSteps() throws -> [ContentStep] {
        var root = URL(fileURLWithPath: #filePath)
        // file, UsoolUIComponentTests, Tests, UsoolUI, Packages, ios: up to the repository root
        for _ in 0..<6 { root.deleteLastPathComponent() }
        let folder = root.appendingPathComponent("content/lessons")
        func unquoted(_ value: String) -> String {
            guard value.count >= 2, value.hasPrefix("'"), value.hasSuffix("'") else { return value }
            return String(value.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
        }
        var steps: [ContentStep] = []
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        for file in files where file.hasSuffix(".md") {
            let text = try String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8)
            var inSteps = false
            var title: String?
            var count: String?
            func flush() {
                if let title { steps.append(ContentStep(title: title, count: count)) }
                (title, count) = (nil, nil)
            }
            for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
                if line.hasPrefix(":::steps") { inSteps = true; continue }
                if inSteps, line.hasPrefix(":::") { flush(); inSteps = false; continue }
                guard inSteps else { continue }
                if line.hasPrefix("- n:") { flush() }
                if line.hasPrefix("  title: ") { title = unquoted(String(line.dropFirst(9))) }
                if line.hasPrefix("  count: ") { count = unquoted(String(line.dropFirst(9))) }
            }
        }
        return steps
    }

    /// The longest title by characters, and the title holding the longest single word.
    private static func realTitles() throws -> [ContentStep] {
        let steps = try contentSteps()
        let longest = try #require(steps.max { $0.title.count < $1.title.count })
        func widestWord(_ step: ContentStep) -> Int { step.title.split(separator: " ").map(\.count).max() ?? 0 }
        let longestWord = try #require(steps.max { widestWord($0) < widestWord($1) })
        return [longest, longestWord]
    }

    /// How a title is set: the detailed card's headline, or the compact card's body L extra bold.
    private enum TitleKind {
        case detailed, compact
    }

    /// The width of `text` set as a step title at a text size.
    private static func titleWidth(of text: String, at size: DynamicTypeSize, kind: TitleKind = .detailed) -> CGFloat {
        UsoolFonts.register()
        let host: UIHostingController<AnyView>
        switch kind {
        case .detailed:
            let label = UsoolText(verbatim: text, style: .headline)
            host = UIHostingController(rootView: AnyView(label.fixedSize().environment(\.dynamicTypeSize, size)))
        case .compact:
            let label = UsoolText(verbatim: text, style: .bodyL, weight: .extrabold)
            host = UIHostingController(rootView: AnyView(label.fixedSize().environment(\.dynamicTypeSize, size)))
        }
        return host.sizeThatFits(in: CGSize(width: 4000, height: 4000)).width
    }

    private static func wrappedLineCount(
        _ words: [String], width: CGFloat, at size: DynamicTypeSize, kind: TitleKind
    ) -> Int {
        var lines = 1
        var line = ""
        for word in words {
            let candidate = line.isEmpty ? word : line + " " + word
            if titleWidth(of: candidate, at: size, kind: kind) <= width {
                line = candidate
            } else {
                lines += 1
                line = word
            }
        }
        return lines
    }

    /// Lines of title ink in a rendered card: the title is the only black text (the body is 222222), and a gap of
    /// more than two points between rows of ink starts a new line.
    private static func drawnTitleLines(_ probe: PixelProbe) -> Int {
        let ink = probe.points(near: PixelProbe.RGB(UsoolColor.Text.primary), tolerance: 6)
        let rows = Set(ink.map { Int($0.y * probe.scale) }).sorted()
        var lines = 0
        var previous: Int?
        for row in rows {
            if previous == nil || CGFloat(row - previous!) > 2 * probe.scale { lines += 1 }
            previous = row
        }
        return lines
    }

    private struct Fit {
        let what: String
        let widest: (word: String, width: CGFloat)
        let given: CGFloat
        let wrapped: Int
        let drawn: Int
        var wordFits: Bool { widest.width <= given }
    }

    /// Renders a card with a real title at a size and width, and measures what the title does.
    private func fit(
        _ step: ContentStep, level: StepLevel?, size: SnapshotTextSize, device: SnapshotDevice, kind: TitleKind
    ) throws -> Fit {
        let card = StepCard(
            number: 3, title: step.title, count: level == nil ? nil : step.count, level: level, text: body
        )
        let probe = try #require(PixelProbe(card.padding(20), device: device, textSize: size))
        let given = device.width - 40 - 2 * CardVariant.standard.padding
        let words = step.title.split(separator: " ").map(String.init)
        let widest = words.map { ($0, Self.titleWidth(of: $0, at: size.dynamicType, kind: kind)) }
            .max { $0.1 < $1.1 }!
        let tag = level.map { "\($0)" } ?? "compact"
        return Fit(
            what: "\"\(step.title)\" \(tag) at \(size) on \(device.width) pt",
            widest: widest, given: given,
            wrapped: Self.wrappedLineCount(words, width: given, at: size.dynamicType, kind: kind),
            drawn: Self.drawnTitleLines(probe)
        )
    }

    private func everyFit(kind: TitleKind) throws -> [Fit] {
        var fits: [Fit] = []
        for step in try Self.realTitles() {
            for size in [SnapshotTextSize.ax3, .ax5] {
                for device in [SnapshotDevice.iPhoneSE, .iPhone17] {
                    let levels: [StepLevel?] = kind == .detailed ? StepLevel.allCases.map { Optional($0) } : [nil]
                    for level in levels {
                        fits.append(try fit(step, level: level, size: size, device: device, kind: kind))
                    }
                }
            }
        }
        return fits
    }

    // A word is never broken when it fits the width the title is given: the lines drawn are the lines a word wrap
    // gives. A word wider than the card cannot fit anywhere and is covered by the third test.
    @Test("03 §8 a real step title wraps between words at AX3 and AX5 on both widths, with either tag")
    func noWordBreaksInARealTitleAtAccessibilitySizes() throws {
        let fits = try everyFit(kind: .detailed)
        #expect(fits.count == 16)
        for fit in fits where fit.wordFits {
            #expect(fit.drawn == fit.wrapped, "\(fit.what): \(fit.drawn) lines drawn, \(fit.wrapped) by word wrap")
        }
        #expect(fits.filter(\.wordFits).count >= 12, "most combinations are actually checked")
    }

    @Test("03 §8 the same holds for the compact card, whose title has no count or tag")
    func noWordBreaksInACompactTitleAtAccessibilitySizes() throws {
        let fits = try everyFit(kind: .compact)
        for fit in fits where fit.wordFits {
            #expect(fit.drawn == fit.wrapped, "\(fit.what): \(fit.drawn) lines drawn, \(fit.wrapped) by word wrap")
        }
        #expect(fits.filter(\.wordFits).count >= 6, "most combinations are actually checked")
    }

    // Recorded, not hidden: the one real word that is wider than the card's text width. It breaks in the card
    // however the header is laid out; the fix is a design decision (ADR 025 notes it), not this layout.
    @Test func theOnlyRealWordWiderThanTheCardHasTwelveLettersAtAX5On375Points() throws {
        let tooWide = try everyFit(kind: .detailed).filter { !$0.wordFits }
        #expect(tooWide.count == 2, "\(tooWide.map(\.what))")
        #expect(tooWide.allSatisfy { $0.what.contains("at ax5 on 375.0 pt") && $0.widest.width - $0.given < 10 })
    }

    @Test func theLongestRealTitleCameFromTheContentFiles() throws {
        let titles = try Self.realTitles()
        #expect(titles.allSatisfy { $0.title.count > 20 || $0.title.split(separator: " ").count > 3 })
        #expect(try Self.contentSteps().count > 50, "the scan found the steps of the lessons")
    }

}
