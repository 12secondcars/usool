import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PrayerTimeCard")
struct PrayerTimeCardTests {
    private typealias Samples = PreviewSamples

    private func card(_ index: Int, isNext: Bool = false) -> PrayerTimeCard {
        PrayerTimeCard(
            name: Samples.prayerNames[index], englishName: Samples.prayerEnglish[index],
            arabicName: Samples.prayerArabic[index], time: Samples.prayerTimes[index],
            window: Samples.prayerWindows[index], units: Samples.prayerUnits[index],
            firstTwoAloud: Samples.prayerAloud[index], isNext: isNext
        )
    }

    private var list: some View {
        VStack(spacing: UsoolSpace.scale[4]) {
            ForEach(0..<5, id: \.self) { card($0, isNext: $0 == 2) }
        }
        .padding(20)
    }

    @Test func fivePrayersWithTheNextOutlinedAtDefaultAndAX3() {
        assertSnapshot(of: list, name: "prayertimecard_list", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func widestRowsAtAX5OnBothPhones() {
        // Zuhr has the widest time (12:06 PM) and Maghrib the longest name.
        let view = VStack(spacing: UsoolSpace.scale[4]) { card(1); card(3) }.padding(20)
        assertSnapshot(of: view, name: "prayertimecard_ax5_widest", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(
            of: card(2, isNext: true).padding(20), name: "prayertimecard_ax5", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-09 the next prayer is the gold outlined card, the others are standard")
    func variants() {
        #expect(card(2, isNext: true).variant == .outlinedGold)
        #expect(card(2).variant == .standard)
    }

    @Test("A11Y-3 the next card says so in its label, the others do not")
    func nextIsSaidInWords() {
        let next = PrayerTimeCard.headerLabel(name: "ʿAsr", englishName: "Afternoon", isNext: true)
        #expect(next == "Next prayer: ʿAsr, Afternoon")
        #expect(PrayerTimeCard.headerLabel(name: "Fajr", englishName: "Dawn", isNext: false) == "Fajr, Dawn")
    }

    @Test("G2-09 the card shows the time, the window text and the units line it is given")
    func cardShows() {
        let shown = ViewReflection.texts(in: card(2)).map(\.string)
        #expect(shown.contains("2:24 PM"))
        #expect(shown.contains(Samples.prayerWindows[2]))
        #expect(shown.contains("4 units · all silent"))
        let fajr = ViewReflection.texts(in: card(0)).map(\.string)
        #expect(fajr.contains("6:04 AM"))
        #expect(fajr.contains("2 units · first two aloud"))
    }

    @Test("A11Y-3 the card says one sentence for the name and units; the blocks are hidden, the next card says so")
    func cardSays() {
        let next = ViewReflection.attachments(in: card(2, isNext: true)).filter { !$0.labels.isEmpty }
        #expect(next.count == 2)
        #expect(next[0].labels == ["Next prayer: ʿAsr, Afternoon. 4 units, all silent"])
        #expect(!next[0].hiddenByAncestor)
        #expect(next[1].labels == ["4 units, all silent"], "the blocks' own label")
        #expect(next[1].hiddenByAncestor, "is not a second stop")
        let zuhr = ViewReflection.attachments(in: card(1)).flatMap(\.labels)
        #expect(zuhr.first == "Zuhr, Midday. 4 units, all silent")
    }

    @Test("G2-09 the title is set like UsoolText: the style's tracking, never below the no-ligature floor")
    func titleTracking() {
        let name = TwoStyleTitle.Run(text: "ʿAsr", style: .headline, weight: nil, color: UsoolColor.Text.primary)
        let english = TwoStyleTitle.Run(
            text: " · Afternoon", style: .caption, weight: .semibold, color: UsoolColor.Text.muted
        )
        let attributed = TwoStyleTitle.attributed(
            first: name, second: english, firstTracking: UsoolFont.tracking(.headline),
            secondTracking: UsoolFont.tracking(.caption)
        )
        let runs = Array(attributed.runs)
        #expect(runs.count == 2)
        #expect(runs[0].tracking == max(UsoolFont.tracking(.headline), UsoolFont.ligatureFreeTracking))
        #expect(runs[1].tracking == max(UsoolFont.tracking(.caption), UsoolFont.ligatureFreeTracking))
        #expect(runs.allSatisfy { ($0.tracking ?? 0) >= UsoolFont.ligatureFreeTracking })
    }

    @Test("G2-09 the card uses the prototype's compact metrics: 12 and 16 padding, 8 between rows")
    func usesCompactCard() {
        var compact: [Bool] = []
        ViewReflection.walk(card(1), hidden: false, intoBodies: false) { node, _ in
            guard String(describing: type(of: node)).hasPrefix("Card<") else { return }
            compact += Mirror(reflecting: node).children.compactMap { $0.label == "compact" ? $0.value as? Bool : nil }
        }
        #expect(compact == [true])
        #expect(CardMetrics.rowSpacing(compact: true) == UsoolSpace.scale[4])
    }

    @Test("A11Y-3 the unit line and the blocks agree for Maghrib (3 units, first two aloud)")
    func unitLine() {
        let locale = Locale(identifier: "en_CA")
        #expect(UnitBlocks.line(units: 3, firstTwoAloud: true, locale: locale) == "3 units · first two aloud")
        #expect(UnitBlocks(units: 3, firstTwoAloud: true).isAloud == [true, true, false])
    }

    // MARK: Large text

    /// 4:43 PM in Toronto on 29 Nov 2026, formatted the way the app formats a time: the format style puts U+202F
    /// (narrow no-break space) before PM, so the time is one unbreakable word.
    private static var maghribTime: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SnapshotSettings.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 16, minute: 43))!
        return date.formatted(
            Date.FormatStyle(date: .omitted, time: .shortened, locale: SnapshotSettings.locale,
                             timeZone: SnapshotSettings.timeZone)
        )
    }

    private static let smallPhoneContentWidth: CGFloat = 375 - 2 * 20 - 2 * UsoolSpace.scale[8]

    private func header(time: String) -> PrayerTimeHeader {
        PrayerTimeHeader(
            name: Samples.prayerNames[3], englishName: Samples.prayerEnglish[3], arabicName: Samples.prayerArabic[3],
            time: time, units: 3, firstTwoAloud: true, isNext: false
        )
    }

    @Test("A11Y-5 at AX5 on 375 pt Maghrib's formatted time keeps its natural width: on one line and not clipped")
    func maghribTimeKeepsItsWidthAtAX5() {
        let time = Self.maghribTime
        #expect(time.contains("\u{202F}"), "the formatted time has a narrow no-break space, so it cannot wrap")
        let textSize = DynamicTypeSize.accessibility5
        let sut = header(time: time)
        let timeSize = LayoutMeasure.size(of: sut.timeText, width: nil, textSize: textSize)
        let arabicSize = LayoutMeasure.size(of: sut.arabic, width: nil, textSize: textSize)
        let namesSize = LayoutMeasure.size(of: sut.names, width: Self.smallPhoneContentWidth, textSize: textSize)
        let gap = CardMetrics.rowSpacing(compact: true)
        let rowFits = timeSize.width + UsoolSpace.scale[6] + arabicSize.width <= Self.smallPhoneContentWidth
        // One line for the time is its natural single-line height.
        let oneLine = LayoutMeasure.size(of: UsoolText(verbatim: time, style: .body, weight: .extrabold), width: nil,
                                         textSize: textSize)
        #expect(abs(timeSize.height - oneLine.height) < 1)
        let size = LayoutMeasure.size(of: sut, width: Self.smallPhoneContentWidth, textSize: textSize)
        let expected = rowFits
            ? namesSize.height + gap + max(timeSize.height, arabicSize.height)
            : namesSize.height + gap + timeSize.height + gap + arabicSize.height
        #expect(abs(size.height - expected) < 1, "\(size.height) vs \(expected), time \(timeSize.width) pt wide")
        // The time is never offered less than it needs: the widest thing in the header is at most the content width.
        #expect(timeSize.width <= Self.smallPhoneContentWidth)
        // And the row is not chosen when the time and the Arabic name do not both fit whole.
        #expect(rowFits || size.height > namesSize.height + gap + max(timeSize.height, arabicSize.height) + 1)
    }

    /// 12:06 in Toronto on 29 Nov 2026 (the fixture's Dhuhr), formatted by `Date.FormatStyle` in en_CA.
    private static var dhuhrTime: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SnapshotSettings.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 12, minute: 6))!
        return date.formatted(
            Date.FormatStyle(
                date: .omitted, time: .shortened, locale: SnapshotSettings.locale, timeZone: SnapshotSettings.timeZone
            )
        )
    }

    @Test("A11Y-5 at AX5 on 375 pt a Canadian-format 12:06 is one line and not clipped")
    func dhuhrTimeIsOneLineAtAX5() {
        let time = Self.dhuhrTime
        #expect(time.hasPrefix("12:06"), "the time is formatted by en_CA from fixed components: \(time)")
        let textSize = DynamicTypeSize.accessibility5
        let sut = header(time: time)
        let width = Self.smallPhoneContentWidth
        let oneLine = LayoutMeasure.size(
            of: UsoolText(verbatim: time, style: .body, weight: .extrabold), width: nil, textSize: textSize
        )
        // The time is one line (its natural height) and no wider than the line, so it is not clipped: the header
        // assumes a time fits the line, and this is the check for that assumption.
        let timeSize = LayoutMeasure.size(of: sut.timeText, width: nil, textSize: textSize)
        #expect(abs(timeSize.height - oneLine.height) < 1)
        #expect(timeSize.width >= oneLine.width - 0.5, "the time view is at least as wide as its text")
        #expect(oneLine.width <= width, "the time is \(oneLine.width) pt on a \(width) pt line")
        // In the whole header the time keeps its single-line height and the header stays inside the line.
        let size = LayoutMeasure.size(of: sut, width: width, textSize: textSize)
        let names = LayoutMeasure.size(of: sut.names, width: width, textSize: textSize).height
        let arabic = LayoutMeasure.size(of: sut.arabic, width: nil, textSize: textSize)
        let gap = CardMetrics.rowSpacing(compact: true)
        let stacked = names + gap + oneLine.height + gap + arabic.height
        let beside = names + gap + max(oneLine.height, arabic.height)
        let fits = abs(size.height - stacked) < 1 || abs(size.height - beside) < 1
        #expect(fits, "\(size.height) vs \(stacked), \(beside)")
        #expect(size.width <= width + 0.5)
    }
}
