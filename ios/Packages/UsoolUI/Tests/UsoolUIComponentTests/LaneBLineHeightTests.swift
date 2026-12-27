import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-61, ADR 025 rule B for lane B. Where the frame declares a `line-height` for a text (the element or an ancestor),
/// the text takes the table's line height (`.declared`). Each test makes the real component draw the same text on one
/// line and on two, and holds the difference (one line pitch) to `lineHeight x size` of the style, at the default size
/// and at AX3. Each test has a control: a text the frame does not declare, drawn by the same kind of component, keeps
/// the font's own line, so the measure tells the two apart. The classification is in
/// `docs/fidelity/g2/line-height/call-sites.md`.
@MainActor
@Suite("Lane B line height")
struct LaneBLineHeightTests {
    private typealias Samples = PreviewSamples
    private static let tolerance: CGFloat = 0.5

    private struct TextSize {
        let type: DynamicTypeSize
        let category: UIContentSizeCategory
        let label: String
    }

    private static let sizes = [
        TextSize(type: .large, category: .large, label: "default"),
        TextSize(type: .accessibility3, category: .accessibilityExtraLarge, label: "AX3"),
    ]

    private static func height(_ view: some View, at type: DynamicTypeSize) -> CGFloat {
        LayoutMeasure.size(of: view, width: 362, textSize: type).height
    }

    /// The distance between two lines of the text the component draws.
    private static func pitch<Content: View>(_ make: (String) -> Content, at type: DynamicTypeSize) -> CGFloat {
        height(make("A\nA"), at: type) - height(make("A"), at: type)
    }

    private static func scaled(_ style: UsoolFont.Style, at category: UIContentSizeCategory) -> CGFloat {
        let table: [Font.TextStyle: UIFont.TextStyle] = [
            .largeTitle: .largeTitle, .title: .title1, .title2: .title2, .title3: .title3, .headline: .headline,
            .body: .body, .callout: .callout, .subheadline: .subheadline, .footnote: .footnote, .caption: .caption1,
        ]
        return UIFontMetrics(forTextStyle: table[style.relativeTo] ?? .body)
            .scaledValue(for: style.size, compatibleWith: UITraitCollection(preferredContentSizeCategory: category))
    }

    private static func declaredPitch(_ style: UsoolFont.Style, _ size: TextSize) -> CGFloat {
        style.lineHeight * scaled(style, at: size.category)
    }

    /// The font's own line (what a label keeps), which differs from the table's pitch for every style used here.
    private static func naturalPitch(_ style: UsoolFont.Style, _ size: TextSize) -> CGFloat {
        UsoolFonts.register()
        let scaledSize = scaled(style, at: size.category)
        let font = UIFont(name: "\(UsoolFontName.sans)-Regular", size: scaledSize) ?? .systemFont(ofSize: scaledSize)
        return font.ascender - font.descender + font.leading
    }

    private func expectDeclared<Content: View>(
        _ name: String, _ style: UsoolFont.Style, _ make: @escaping (String) -> Content
    ) {
        for size in Self.sizes {
            let measured = Self.pitch(make, at: size.type)
            let expected = Self.declaredPitch(style, size)
            #expect(
                abs(measured - expected) <= Self.tolerance,
                "\(name) at \(size.label): \(measured) pt between lines, the table's \(style) is \(expected)"
            )
            // The control: the table's pitch is not the font's own line, so a label left natural would fail.
            let natural = Self.naturalPitch(style, size)
            #expect(abs(expected - natural) > 0.9, "\(name) at \(size.label): the control cannot tell the two apart")
        }
    }

    // MARK: Declared (Home 47, Times 49 and 79, Qibla 73, Words 45, Names 44, Heart 34)

    @Test("G2-61 the Next prayer description is at the table's caption pitch (Home.dc.html:47, 13 px, 1.5)")
    func nextPrayerDescription() {
        expectDeclared("description", .caption) { text in
            NextPrayerCard(
                kicker: "Next prayer", name: Samples.prayerNames[2], time: Samples.prayerTimes[2],
                arabicName: Samples.prayerArabic[2], description: text,
                prayers: Samples.nextCardPrayers(hanafi: false), ctaTitle: "Open", onToggle: { _, _ in },
                onNotStartedTap: { _ in }, onOpenWalkthrough: {}
            )
        }
    }

    @Test("G2-61 the no-location message is multi-line prose in a NEW state: the table's caption pitch")
    func noLocationMessage() {
        expectDeclared("message", .caption) { text in
            NextPrayerCard(
                kicker: "Next prayer",
                noLocation: .init(
                    title: Samples.noLocationTitle, message: text, primaryTitle: Samples.noLocationUseLocation,
                    secondaryTitle: Samples.noLocationChooseCity
                ),
                onUseLocation: {}, onChooseCity: {}
            )
        }
    }

    @Test("G2-61 the prayer window is at the table's micro pitch (Times.dc.html:49, 12 px, 1.45)")
    func prayerWindow() {
        expectDeclared("window", .micro) { text in
            PrayerTimeCard(
                name: Samples.prayerNames[1], englishName: Samples.prayerEnglish[1],
                arabicName: Samples.prayerArabic[1], time: Samples.prayerTimes[1], window: text,
                units: Samples.prayerUnits[1], firstTwoAloud: Samples.prayerAloud[1]
            )
        }
    }

    @Test("G2-61 the fasting note is at the table's micro pitch (Times.dc.html:79, 12 px, 1.4)")
    func fastingNote() {
        expectDeclared("note", .micro) { text in
            FastingCard(
                title: "If fasting today",
                suhurEnds: .init(label: "Suhur ends", value: "6:04 AM", spokenValue: "6:04 AM"),
                iftar: .init(label: "Iftar", value: "4:43 PM", spokenValue: "4:43 PM"),
                length: .init(label: "Length", value: "10h 39m", spokenValue: "10 hours 39 minutes"), note: text
            )
        }
    }

    @Test("G2-61 the place in the Qiblah stats is at the table's body pitch (Qibla.dc.html:73, 15 px, 1.25)")
    func qiblahPlace() {
        expectDeclared("place", .body) { text in
            QiblahStats(
                bearingDegrees: 295.2, direction: .northWest, distanceKm: 7_920, placeName: text,
                placeNote: "Your location"
            )
        }
    }

    @Test("G2-61 a word's definition is at the table's caption pitch (Words.dc.html:45, 13 px, 1.5)")
    func wordDefinition() {
        let word = Samples.firstWord
        expectDeclared("definition", .caption) { text in
            WordCard(
                transliteration: word.transliteration, english: word.english, arabic: word.arabic, definition: text
            )
        }
    }

    @Test("G2-61 a Name's meaning is at the table's caption pitch (Names.dc.html:44, 13 px, 1.45)")
    func nameMeaning() {
        let name = Samples.firstName
        expectDeclared("meaning", .caption) { text in
            NameCard(
                number: name.number, transliteration: name.transliteration, arabic: name.arabic,
                english: name.english, meaning: text
            )
        }
    }

    @Test("G2-61 a heart state's explanation is at the table's bodyS pitch (Heart.dc.html:34, 14 px, 1.55)")
    func stateExplanation() {
        let state = Samples.firstState
        expectDeclared("explanation", .bodyS) { text in
            HeartStateCard(
                when: state.when, response: state.response, explanation: text, arabic: state.arabic,
                transliteration: state.transliteration, english: state.english, isSelected: true, onSelect: {}
            )
        }
    }

    // MARK: Natural (the frame declares none): the compact duaa panel's two lines, Heart.dc.html:35-37

    @Test("G2-61 the compact panel's transliteration and meaning declare no line height, so they stay natural")
    func compactPanelStaysNatural() {
        let state = Samples.firstState
        for size in Self.sizes {
            let transliteration = Self.pitch({ text in
                ArabicPanel(
                    parts: [.transliteration, .english], arabic: state.arabic, transliteration: text,
                    english: "A", arabicStyle: .s, layout: .compact, onReveal: {}
                )
            }, at: size.type)
            #expect(
                abs(transliteration - Self.naturalPitch(.caption, size)) <= 1,
                "transliteration at \(size.label): \(transliteration), natural \(Self.naturalPitch(.caption, size))"
            )
            #expect(abs(Self.declaredPitch(.caption, size) - Self.naturalPitch(.caption, size)) > 0.9, "control")
            let meaning = Self.pitch({ text in
                ArabicPanel(
                    parts: [.transliteration, .english], arabic: state.arabic, transliteration: "A",
                    english: text, arabicStyle: .s, layout: .compact, onReveal: {}
                )
            }, at: size.type)
            #expect(
                abs(meaning - Self.naturalPitch(.micro, size)) <= 1,
                "meaning at \(size.label): \(meaning), natural \(Self.naturalPitch(.micro, size))"
            )
            #expect(abs(Self.declaredPitch(.micro, size) - Self.naturalPitch(.micro, size)) > 0.9, "control")
        }
    }
}
