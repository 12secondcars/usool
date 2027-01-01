import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

extension PixelProbe {
    /// The box, in points, that holds every pixel within `tolerance` of `target`; `nil` when there is none.
    func box(of target: RGB, tolerance: Int = 6, inColumnsFrom left: CGFloat = 0) -> CGRect? {
        var (minColumn, minRow, maxColumn, maxRow) = (Int.max, Int.max, -1, -1)
        for row in 0..<pixels.height {
            for column in Int(left * CGFloat(scale))..<pixels.width
            where color(column: column, row: row).distance(to: target) <= tolerance {
                (minColumn, maxColumn) = (min(minColumn, column), max(maxColumn, column))
                (minRow, maxRow) = (min(minRow, row), max(maxRow, row))
            }
        }
        guard maxColumn >= 0 else { return nil }
        let scale = CGFloat(self.scale)
        return CGRect(
            x: CGFloat(minColumn) / scale, y: CGFloat(minRow) / scale,
            width: CGFloat(maxColumn - minColumn + 1) / scale, height: CGFloat(maxRow - minRow + 1) / scale
        )
    }

    /// How many pixels are not `background`, whatever their colour.
    func inkCount(against background: RGB) -> Int {
        var count = 0
        for row in 0..<pixels.height {
            for column in 0..<pixels.width where isInk(column: column, row: row, against: background) { count += 1 }
        }
        return count
    }
}

/// The measured and drawn-pixel tests of `TourOverlay` (a second file so each stays a readable size).
@MainActor
extension TourOverlayTests {
    // Measured: with every real title, paragraph and tip, nothing is cut off and no word is broken at AX5 on 375.

    var available: CGFloat { 375 - 2 * Overlay.horizontalPadding }

    var everyStop: [OnboardingSamples.TourStopSample] { Self.profiles.flatMap(\.stops) }

    @Test func noWordOfARealTitleKickerOrParagraphIsBrokenAtAX5On375() {
        let resolved = everyStop.map { Overlay.resolve($0.body, lessonCount: Samples.lessonCount) }
        let title = OnboardingMeasure.widest(
            of: everyStop.map(\.title), style: Overlay.titleStyle, weight: nil, textSize: .ax5
        )
        let kicker = OnboardingMeasure.widest(
            of: everyStop.map(\.kicker), style: Overlay.kickerStyle, weight: nil, textSize: .ax5
        )
        let body = OnboardingMeasure.widest(of: resolved, style: Overlay.bodyStyle, weight: nil, textSize: .ax5)
        #expect(title.width <= available, "title word \(title.word): \(title.width) of \(available)")
        #expect(kicker.width <= available, "kicker word \(kicker.word): \(kicker.width) of \(available)")
        #expect(body.width <= available, "paragraph word \(body.word): \(body.width) of \(available)")
        // Positive control. This measures `UsoolText` words, and `titleL` is relative to `.title`, whose AX5 size
        // is exactly twice its default (the measured ratio is 2.00), so the check asserts that scale, not "more
        // than twice": 1.9 separates "Dynamic Type applied" from "not applied" (1.0) with room for rounding.
        let small = OnboardingMeasure.widest(
            of: everyStop.map(\.title), style: Overlay.titleStyle, weight: nil, textSize: .standard
        )
        #expect(title.width >= small.width * 1.9, "AX5 \(title.width), default \(small.width)")
    }

    @Test func noWordOfARealTipIsBrokenAtAX5On375() {
        let tips = everyStop.flatMap(\.tips)
        var widest: (word: String, width: CGFloat) = ("", 0)
        for word in tips.flatMap(OnboardingMeasure.words) {
            let needed = fittedSize(of: TourTipRow(text: word).fixedSize(), width: 4000, textSize: .ax5).width
            if needed > widest.width { widest = (word, needed) }
        }
        #expect(widest.width <= available, "tip word \(widest.word) needs \(widest.width) of \(available)")
        #expect(widest.width > 100)
    }

    @Test func theLongestRealTipWrapsAndTheOverlayGrowsWithItAtAX5() {
        let longest = everyStop.flatMap(\.tips).max { $0.count < $1.count } ?? ""
        let row = TourTipRow(text: longest)
        let small = fittedSize(of: row, width: available, textSize: .standard)
        let large = fittedSize(of: row, width: available, textSize: .ax5)
        #expect(large.width <= available + 0.5)
        #expect(large.height > small.height * 3, "\(small) then \(large)")
    }

    /// All 24 stops (three profiles by eight) fit the width of the narrowest phone at AX5, nothing wider than it.
    @Test func everyStopOfEveryProfileFitsTheWidthAtAX5On375() {
        var widest: CGFloat = 0
        for profile in Self.profiles.indices {
            for position in 1...Self.profiles[profile].stops.count {
                let whole = fittedSize(of: screen(profile: profile, position: position), width: 375, textSize: .ax5)
                widest = max(widest, whole.width)
                #expect(whole.width <= 375.5, "profile \(profile) stop \(position): \(whole)")
            }
            let finish = fittedSize(of: TourOverlayFinishSample(profile: profile), width: 375, textSize: .ax5)
            #expect(finish.width <= 375.5, "profile \(profile) finish with its start list: \(finish)")
        }
        // Positive control: the measure sees the overlay fill the width it is offered.
        #expect(widest > 374)
    }

    /// The renderer cannot write an image taller than 8192 px (2730 pt at 3x). Measured after rule B: the finish stop
    /// of every profile with its whole start list, at AX5 on both widths, is under it, so the AX5 snapshot of stop 8
    /// draws the start list too (it was drawn with an empty slot while it was over).
    @Test(arguments: SnapshotDevice.allCases)
    func theFinishStopWithItsStartListAtAX5IsUnderTheRenderersLimit(device: SnapshotDevice) {
        let limit = 8192 / SnapshotSettings.scale
        var tallest: CGFloat = 0
        for profile in Self.profiles.indices {
            let height = fittedSize(of: TourOverlayFinishSample(profile: profile), width: device.width, textSize: .ax5)
                .height
            tallest = max(tallest, height)
            #expect(height < limit, "profile \(profile) at \(device.width) pt is \(height) pt, limit \(limit)")
        }
        // Positive control: the measure sees a tall view (the finish stop at AX5 is over 2000 pt).
        #expect(tallest > 2000, "tallest \(tallest)")
    }

    // Design, read from what is drawn

    private func strip(_ tab: UsoolTab?, size: SnapshotTextSize = .standard) throws -> PixelProbe {
        try #require(PixelProbe(TourTabStrip(highlighted: tab, onSelect: nil), textSize: size))
    }

    private var tint: PixelProbe.RGB { .init(UsoolColor.Surface.greenTint) }
    private var gold: PixelProbe.RGB { .init(UsoolColor.Brand.gold) }

    /// The ring hugs the item as the frame's does (TourBody.dc.html:315): a tint of at least 64 by 52 pt, centred
    /// in the fifth of the strip, with the 2 pt gold ring just outside it, as the frame's box-shadow is.
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func theHighlightHugsTheItemAndSitsInTheMiddleOfItsSlot(size: SnapshotTextSize) throws {
        let lit = try strip(.path, size: size)
        let slotWidth = lit.pointSize.width / CGFloat(UsoolTab.allCases.count)
        let item = try #require(lit.box(of: tint), "no tint drawn")
        // At the default size the item is its minimum; at AX3 the label (held at AX1) is taller, so the item grows.
        let minimum = TourTabItem.ringMinimumSize
        if size == .standard {
            #expect(abs(item.width - minimum.width) <= 1.5 && abs(item.height - minimum.height) <= 1.5, "tint \(item)")
        } else {
            #expect(item.width >= minimum.width - 1.5 && item.height >= minimum.height - 1.5, "tint \(item)")
        }
        #expect(item.width < slotWidth - 4, "the ring fills the slot: \(item) in \(slotWidth)")
        #expect(abs(item.midX - 1.5 * slotWidth) <= 1.5, "not centred in its slot: \(item)")
        let middle = (UsoolTabBar.height - UsoolTabBar.bottomPadding) / 2
        #expect(abs(item.midY - middle) <= 1.5, "not centred in the bar: \(item)")
        let ring = try #require(lit.box(of: gold), "no ring drawn")
        #expect(abs(ring.width - item.width - 2 * TourTabItem.ringWidth) <= 1.5, "ring \(ring), tint \(item)")
        #expect(abs(ring.height - item.height - 2 * TourTabItem.ringWidth) <= 1.5, "ring \(ring), tint \(item)")
        // Controls: with no highlight there is neither tint nor ring, and the other four slots never have them.
        let plain = try strip(nil, size: size)
        #expect(plain.box(of: tint) == nil && plain.box(of: gold) == nil)
    }

    @Test func theHighlightIsNotColourAlone() throws {
        // Besides the colour, the active label is bold (more ink than the regular label, drawn in any colour) and
        // the item carries a ring.
        func ink(isActive: Bool) throws -> Int {
            try #require(PixelProbe(UsoolTabFace(tab: .words, isActive: isActive))).inkCount(
                against: .init(UsoolColor.Surface.canvas)
            )
        }
        #expect(try ink(isActive: true) > ink(isActive: false))
        let lit = try strip(.path)
        let off = try strip(nil)
        #expect(lit.box(of: gold) != nil && off.box(of: gold) == nil)
    }

    @Test func theSegmentsAreGreen700ForTheStopsReachedAndTheDefaultBorderForTheRest() throws {
        let drawn = try #require(PixelProbe(screen(position: 3)))
        let row = Overlay.horizontalPadding
        // Header row (44 pt), then the gap (scale[6], 12 pt), then the segments (4 pt high).
        let top = 44 + UsoolSpace.scale[6] + 2
        let width = drawn.pointSize.width - 2 * row
        let segment = (width - 7 * UsoolSpace.scale[2]) / 8
        func colour(_ index: Int) -> PixelProbe.RGB {
            drawn.color(x: row + CGFloat(index) * (segment + UsoolSpace.scale[2]) + segment / 2, y: top)
        }
        #expect(colour(0).distance(to: .init(UsoolColor.Green.s700)) <= 2, "\(colour(0))")
        #expect(colour(2).distance(to: .init(UsoolColor.Green.s700)) <= 2)
        #expect(colour(3).distance(to: .init(UsoolColor.Border.default)) <= 2, "\(colour(3))")
        #expect(colour(7).distance(to: .init(UsoolColor.Border.default)) <= 2)
    }

    // The tip's tick is the frame's path, not a symbol (TourBody.dc.html:199)

    /// The tip's svg as the frame file has it: its size, grid, stroke width and path, read from the file and not from
    /// a constant the view also uses.
    private struct FrameTip {
        let size: CGFloat
        let grid: CGFloat
        let strokeUnits: CGFloat
        let points: [CGPoint]

        /// The ink's box in points: the path's extent in grid units, scaled to the shown size, plus the stroke.
        var inkSize: CGSize {
            let unit = size / grid
            let columns = points.map(\.x), rows = points.map(\.y)
            let stroke = strokeUnits * unit
            return CGSize(
                width: ((columns.max() ?? 0) - (columns.min() ?? 0)) * unit + stroke,
                height: ((rows.max() ?? 0) - (rows.min() ?? 0)) * unit + stroke
            )
        }
    }

    private static func frameTip(_ filePath: String = #filePath) throws -> FrameTip {
        var url = URL(fileURLWithPath: filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        let whole = try String(contentsOf: url.appendingPathComponent("prototype/TourBody.dc.html"), encoding: .utf8)
        // The tip list is the sc-for over `tips`; its first svg is the tick before each tip (other ticks in the frame
        // are the tabs' and the badges').
        let tipsList = try #require(whole.range(of: "list=\"{{ tips }}\""), "the frame has no tips list")
        let text = String(whole[tipsList.upperBound...])
        let tag = try #require(text.firstMatch(of: /<svg[^>]*>[^>]*>/), "no svg after the tips list").output
        func number(_ attribute: Regex<(Substring, Substring)>) throws -> CGFloat {
            CGFloat(try #require(tag.firstMatch(of: attribute).flatMap { Double($0.1) }, "\(tag)"))
        }
        let pathData = try #require(tag.firstMatch(of: /<path d="(M[^"]+)"/)?.1, "\(tag)")
        let numbers = pathData.matches(of: /-?[0-9]+(?:\.[0-9]+)?/).compactMap { Double($0.output) }
        // "M5 12l5 5 9-10": an absolute move, then relative line segments, in pairs.
        try #require(numbers.count == 6, "\(pathData)")
        var points = [CGPoint(x: numbers[0], y: numbers[1])]
        for pair in stride(from: 2, to: numbers.count, by: 2) {
            let last = points[points.count - 1]
            points.append(CGPoint(x: last.x + numbers[pair], y: last.y + numbers[pair + 1]))
        }
        return FrameTip(
            size: try number(/\swidth="([0-9.]+)"/), grid: try number(/viewBox="0 0 ([0-9.]+)/),
            strokeUnits: try number(/stroke-width="([0-9.]+)"/), points: points
        )
    }

    /// The one measure the assertion and both controls use: the ink is the frame's tick (its width and height within
    /// 1.5 pt) and the stroke's line width is the frame's (within a thousandth of a point).
    private static func isTheFramesTick(ink: CGRect, lineWidth: CGFloat, _ frame: FrameTip) -> Bool {
        let expected = frame.inkSize
        return abs(ink.width - expected.width) <= 1.5 && abs(ink.height - expected.height) <= 1.5
            && abs(lineWidth - frame.strokeUnits * frame.size / frame.grid) < 0.001
    }

    @Test func theTipTickIsTheFramesPathAtTheFramesSizeAndStroke() throws {
        let frame = try Self.frameTip()
        #expect(frame.size == 16 && frame.grid == 24 && frame.strokeUnits == 2.6, "the frame's own numbers")
        #expect(frame.points == FrameTick.points, "the frame's path is FrameTick's")
        let green = PixelProbe.RGB(UsoolColor.Green.s700)
        let box = UsoolSpace.scale[8]
        #expect(box == frame.size)
        let style = TourTipRow.tickStyle(box: box)
        #expect(style.lineCap == .round && style.lineJoin == .round)
        let drawn = try #require(PixelProbe(TourTipRow(text: "Tip")))
        let ink = try #require(drawn.box(of: green, tolerance: 40), "no tick drawn")
        let matches = Self.isTheFramesTick(ink: ink, lineWidth: style.lineWidth, frame)
        #expect(matches, "tick \(ink), frame \(frame.inkSize)")

        // Control 1: the earlier heavy checkmark symbol (a font glyph, measured 12.3 by 11.7 pt against the frame's
        // 11.1 by 8.4) has the wrong ink box for the same predicate.
        let symbol = try #require(
            PixelProbe(
                Image(systemName: "checkmark").imageScale(.small).fontWeight(.heavy)
                    .foregroundStyle(UsoolColor.Green.s700)
            )
        )
        let glyph = try #require(symbol.box(of: green, tolerance: 40))
        let glyphMatches = Self.isTheFramesTick(ink: glyph, lineWidth: style.lineWidth, frame)
        #expect(!glyphMatches, "the control cannot tell: \(glyph)")
        // Control 2: the lesson icon's stroke (FrameTick's own 3 units) is not the tip's, for the same predicate.
        let lessonStroke = box * FrameTick.strokeUnits / FrameTick.grid
        #expect(!Self.isTheFramesTick(ink: ink, lineWidth: lessonStroke, frame), "the control cannot tell")
    }
}

/// Filling a screen (G3-26): as a screen draws it, the overlay takes the height it is given and keeps the buttons
/// just above the tab strip, the room going between the tips and the buttons, as `TourBody` does; left as it is, it
/// keeps its own height (the component snapshots), so the room is left below it.
@MainActor
extension TourOverlayTests {
    private static let screenHeight: CGFloat = 760

    private func lowestGreen(_ view: some View) throws -> CGFloat {
        let probe = try #require(PixelProbe(view.frame(height: Self.screenHeight, alignment: .top)))
        return try #require(probe.box(of: .init(UsoolColor.Green.s700), tolerance: 20), "no green drawn").maxY
    }

    @Test func aFillingOverlayKeepsTheButtonsJustAboveTheStrip() throws {
        let strip = UsoolTabBar.height + UsoolSpace.scale[7]
        let filled = try lowestGreen(Overlay.sample(profile: 0, position: 1).fillingHeight())
        #expect(filled >= Self.screenHeight - strip - 60, "the buttons end at \(filled) of \(Self.screenHeight)")
        // Control: the overlay as it is ends well above the same height, so the test needs the filling.
        let natural = try lowestGreen(Overlay.sample(profile: 0, position: 1))
        #expect(natural < filled - 100, "the overlay alone already fills it: \(natural)")
    }
}

/// The screen's wordmark in the header row (H-64 (a), Josh, 1 Jan 2027): `TourBody` draws the logo, "Usool", the
/// position and Skip on one 44 pt row. Branded, the overlay keeps its height at the default size, so the wordmark
/// took no line of its own; its gold dot sits in that first row.
@MainActor
extension TourOverlayTests {
    private func goldTop(_ view: some View) throws -> CGFloat? {
        try #require(PixelProbe(view)).box(of: .init(UsoolColor.Brand.gold), tolerance: 20)?.minY
    }

    @Test func theBrandedHeaderPutsTheWordmarkOnTheRowWithThePositionAndSkip() throws {
        let plain = Overlay.sample(profile: 0, position: 2)
        let branded = plain.branded("Usool")
        let row = Overlay.minimumTargetHeight
        let top = try #require(try goldTop(branded), "no gold dot drawn")
        #expect(top < row, "the wordmark's dot starts at \(top), below the first row")
        // Control: without it, no gold is drawn in that row.
        #expect((try goldTop(plain)).map { $0 >= row } ?? true, "gold in the first row without the wordmark")
        let plainHeight = try #require(PixelProbe(plain)).pointSize.height
        let brandedHeight = try #require(PixelProbe(branded)).pointSize.height
        #expect(abs(brandedHeight - plainHeight) < 1, "the wordmark took a line: \(plainHeight) to \(brandedHeight)")
    }
}
