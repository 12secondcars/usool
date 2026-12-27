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

    /// The path `M5 12l5 5 9-10` in a 24 unit box at 16 pt, stroked 2.6 units with round ends: the ink is 14 units
    /// wide and 10 tall, plus the stroke, in points.
    @Test func theTipTickIsTheFramesPathAt16PointWithAStrokeOf2Point6Units() throws {
        let tipText = "Tip"
        let drawn = try #require(PixelProbe(TourTipRow(text: tipText)))
        let green = PixelProbe.RGB(UsoolColor.Green.s700)
        let tick = try #require(drawn.box(of: green, tolerance: 40), "no tick drawn")
        let box = UsoolSpace.scale[8]
        let unit = box / TourTipTick.boxUnits
        let stroke = TourTipTick.strokeUnits * unit
        let width = (TourTipTick.end.x - TourTipTick.start.x) * unit + stroke
        let height = (TourTipTick.bottom.y - TourTipTick.end.y) * unit + stroke
        #expect(abs(tick.width - width) <= 1.5, "tick \(tick), expected \(width) wide")
        #expect(abs(tick.height - height) <= 1.5, "tick \(tick), expected \(height) tall")
        // The metrics are the frame's: 24 unit box shown at 16 pt, stroke 2.6 units = 1.73 pt, round caps and joins.
        #expect(box == 16)
        let style = TourTipTick.stroke(box: box)
        #expect(abs(style.lineWidth - 2.6 * 16 / 24) < 0.001 && style.lineCap == .round && style.lineJoin == .round)
        // Control: the earlier heavy checkmark symbol is not this size (it was a font glyph, about 11 by 9 pt).
        let symbol = try #require(
            PixelProbe(
                Image(systemName: "checkmark").imageScale(.small).fontWeight(.heavy)
                    .foregroundStyle(UsoolColor.Green.s700)
            )
        )
        let old = try #require(symbol.box(of: green, tolerance: 40))
        #expect(abs(old.width - width) > 0.4 || abs(old.height - height) > 0.4, "the control cannot tell: \(old)")
    }
}
