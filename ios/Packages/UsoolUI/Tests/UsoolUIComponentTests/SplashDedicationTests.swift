import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SplashDedication")
struct SplashDedicationTests {
    typealias Samples = PreviewSamples

    func layout(
        firstTime: Bool = true, minHeight: CGFloat = SplashDedicationTests.frameHeight
    ) -> SplashDedicationLayout {
        SplashDedicationLayout(
            bismillah: Samples.openingBismillah, wordmark: Samples.openingWordmark,
            dedication: Samples.openingDedication, sadaqahJariyah: Samples.openingSadaqahJariyah,
            loadingLabel: Samples.openingLoadingLabel,
            begin: SplashAction(title: Samples.openingBegin, perform: {}),
            firstTime: firstTime ? SplashAction(title: Samples.openingFirstTime, perform: {}) : nil,
            reduceMotion: true, minHeight: minHeight
        )
    }

    func real(
        firstTime: Bool = true, onBegin: @escaping () -> Void = {}, onFirstTime: @escaping () -> Void = {},
        beginFocus: AccessibilityFocusState<Bool>.Binding? = nil
    ) -> SplashDedication {
        SplashDedication(
            bismillah: Samples.openingBismillah, wordmark: Samples.openingWordmark,
            dedication: Samples.openingDedication, sadaqahJariyah: Samples.openingSadaqahJariyah,
            loadingLabel: Samples.openingLoadingLabel,
            begin: SplashAction(title: Samples.openingBegin, perform: onBegin),
            firstTime: firstTime ? SplashAction(title: Samples.openingFirstTime, perform: onFirstTime) : nil,
            beginFocus: beginFocus
        )
    }

    /// The frame is 844 pt tall (`prototype/Splash.dc.html`); a shorter screen scrolls.
    private static let frameHeight: CGFloat = 844

    // Snapshots

    @Test func firstLaunchAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: layout(), name: "splash_first", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func firstLaunchAtAX5OnBothWidths() {
        assertSnapshot(of: layout(), name: "splash_first", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func returningLaunchHasNoWelcomeLink() {
        assertSnapshot(
            of: layout(firstTime: false), name: "splash_returning", sizes: [.standard, .ax3],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func returningLaunchAtAX5() {
        assertSnapshot(
            of: layout(firstTime: false), name: "splash_returning", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    /// H-39 (ag): the Opening on an iPhone SE (375 x 667) at default text size. The picture is the live view's layout
    /// with the screen's height as its minimum, so it is as tall as the screen unless the content is taller.
    private static let seHeight: CGFloat = 667

    @Test func theOpeningOnAnIPhoneSEAtDefaultSize() {
        assertSnapshot(
            of: layout(minHeight: Self.seHeight), name: "splash_se_667", sizes: [.standard], devices: [.iPhoneSE]
        )
    }

    /// Measured, not assumed: whether the Opening's content is taller than the screen on a 375 x 667 iPhone SE.
    /// The figure goes in the G2-49 report and H-39 (ag).
    @Test func theContentHeightOnAnIPhoneSEIsMeasured() {
        let height = HostedSize.size(of: layout(minHeight: 0), width: SnapshotDevice.iPhoneSE.width).height
        #expect(height > Self.seHeight, "the content fits in \(height) pt: the Opening no longer scrolls on an SE")
        #expect(height < 720, "\(height) pt")
    }

    // The words are the approved ones, scalar for scalar (CLAUDE.md rule 1)

    struct Source {
        var catalog: [String: String] = [:]
        var spec: [String: String] = [:]
        var frameLines: [String] = []
    }

    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    static func loadSource() throws -> Source {
        var source = Source()
        let catalogURL = repoRoot.appendingPathComponent("ios/Usool/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: catalogURL)) as? [String: Any]
        let strings = json?["strings"] as? [String: Any] ?? [:]
        for (key, value) in strings where key.hasPrefix("opening.") {
            let entry = value as? [String: Any]
            let english = (entry?["localizations"] as? [String: Any])?["en"] as? [String: Any]
            if let text = (english?["stringUnit"] as? [String: Any])?["value"] as? String { source.catalog[key] = text }
        }
        let spec = try String(contentsOf: repoRoot.appendingPathComponent("docs/09-content-spec.md"), encoding: .utf8)
        let section = spec.components(separatedBy: "### 7.1 Opening").dropFirst().first?
            .components(separatedBy: "### 7.2").first ?? ""
        for line in section.split(separator: "\n") where line.hasPrefix("- `") {
            guard let close = line.dropFirst(3).firstIndex(of: "`") else { continue }
            let name = String(line[line.index(line.startIndex, offsetBy: 3)..<close])
            guard let colon = line.range(of: ": ") else { continue }
            source.spec[name] = String(line[colon.upperBound...])
        }
        let frame = try String(
            contentsOf: repoRoot.appendingPathComponent("prototype/txt/Splash.txt"), encoding: .utf8
        )
        source.frameLines = frame.components(separatedBy: "\n")
        return source
    }

    /// True when two strings hold the same Unicode scalars in the same order (not merely the same characters).
    static func sameScalars(_ one: String, _ other: String) -> Bool {
        Array(one.unicodeScalars) == Array(other.unicodeScalars)
    }

    private var pairs: [(sample: String, key: String)] {
        [
            (Samples.openingBismillah, "bismillah"), (Samples.openingDedication, "dedication"),
            (Samples.openingSadaqahJariyah, "sadaqahJariyah"), (Samples.openingBegin, "begin"),
            (Samples.openingFirstTime, "firstTime"), (Samples.openingLoadingLabel, "loadingLabel"),
        ]
    }

    @Test func everySampleMatchesTheAppCatalogAndSection71ScalarForScalar() throws {
        let source = try Self.loadSource()
        for (sample, key) in pairs {
            let fromCatalog = try #require(source.catalog["opening.\(key)"], "opening.\(key)")
            #expect(Self.sameScalars(sample, fromCatalog), "opening.\(key) differs from the app catalog")
            let fromSpec = try #require(source.spec[key], "\(key) in docs/09 section 7.1")
            #expect(Self.sameScalars(sample, fromSpec), "\(key) differs from docs/09 section 7.1")
        }
    }

    @Test func theBismillahIsTheFramesToo() throws {
        let source = try Self.loadSource()
        #expect(source.frameLines.contains { Self.sameScalars($0, Samples.openingBismillah) })
    }

    @Test func theComparisonSeesASingleChangedScalar() {  // positive control for the tests above
        let phrase = Samples.openingSadaqahJariyah
        #expect(Self.sameScalars(phrase, phrase))
        var scalars = Array(phrase.unicodeScalars)
        scalars.removeAll { $0.value == 0x064E }  // one kind of vowel mark (fatha)
        var stripped = String.UnicodeScalarView()
        stripped.append(contentsOf: scalars)
        #expect(!Self.sameScalars(phrase, String(stripped)))
        #expect(!Self.sameScalars(Samples.openingBegin, Samples.openingBegin + " "))
    }

    @Test func theSourceIsReadAtTestTime() throws {
        let source = try Self.loadSource()
        #expect(source.catalog.count == 6)
        #expect(source.spec.count >= 6)
    }

    private static func hasArabic(_ text: String) -> Bool {
        text.unicodeScalars.contains {
            (0x0600...0x06FF).contains($0.value) || (0x0750...0x077F).contains($0.value)
                || (0xFB50...0xFDFF).contains($0.value) || (0xFE70...0xFEFF).contains($0.value)
        }
    }

    @Test func noArabicIsTypedAnywhereButTheGeneratedFile() throws {
        let root = Self.repoRoot.appendingPathComponent("ios/Packages/UsoolUI")
        let ownFiles = [
            "Sources/UsoolUI/System/SplashDedication.swift", "Sources/UsoolUI/System/NotesLockGate.swift",
            "Sources/UsoolUI/Catalog/LockOpeningG2CatalogPages.swift",
            "Tests/UsoolUIComponentTests/SplashDedicationTests.swift",
            "Tests/UsoolUIComponentTests/NotesLockGateTests.swift",
        ]
        for file in ownFiles {
            let text = try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)
            #expect(!Self.hasArabic(text), "\(file) has Arabic typed in it")
        }
        let generated = try String(
            contentsOf: root.appendingPathComponent("Sources/UsoolUI/Previews/OpeningG2PreviewSamples.swift"),
            encoding: .utf8
        )
        #expect(Self.hasArabic(generated))  // positive control: the scan does see Arabic
    }

    // Accessibility, read off the view

    /// The Arabic runs show up in the probe under the font's name (a `Text` built from an `AttributedString` keeps
    /// its string inside the attributes), and the two Latin sentences as empty strings; their words are read from the
    /// accessibility labels. The words themselves are proved by the scalar tests above; this reads the order.
    private static let arabicRun = "Amiri-Regular"

    @Test func voiceOverReadsBismillahThenDedicationThenArabicThenTheBarThenContinue() {
        let probe = ViewProbe(real())
        // Text leaves in tree order, without the wordmark (hidden): Arabic, dedication, Arabic, begin, Welcome link.
        let spoken = probe.texts.filter { $0 != Samples.openingWordmark }
        #expect(spoken == [Self.arabicRun, "", Self.arabicRun, Samples.openingBegin, ""])
        // The labelled elements, in tree order: dedication (no markers), loading bar, Welcome link (no markers).
        let labels = probe.attachments.filter { $0.isHidden != true }.compactMap(\.label)
        let expected = [
            InlineMarkup.plain(Samples.openingDedication), Samples.openingLoadingLabel,
            InlineMarkup.plain(Samples.openingFirstTime),
        ]
        #expect(labels == expected)
        #expect(probe.instanceCount(ofTypeEndingWith: "UsoolUI.ArabicText") == 2)
    }

    @Test func theLogoWordmarkAndRuleAreHiddenFromVoiceOver() {
        let probe = ViewProbe(real())
        #expect(probe.attachments.contains { $0.isHidden == true && $0.texts.contains(Samples.openingWordmark) })
        let spokenAttachments = probe.attachments.filter { $0.isHidden != true }
        #expect(spokenAttachments.allSatisfy { !$0.texts.contains(Samples.openingWordmark) })
    }

    @Test func theArabicIsTaggedForTheArabicVoiceAndSetRightToLeftOnItsOwnView() {
        #expect(ArabicText.speechLanguage == "ar")
        #expect(ArabicText.layoutDirection == .rightToLeft)
        let tagged = ArabicText.attributed(Samples.openingBismillah)
        #expect(tagged.runs.allSatisfy { $0.speechLanguage == "ar" })
        #expect(String(tagged.characters).unicodeScalars.elementsEqual(Samples.openingBismillah.unicodeScalars))
    }

    @Test func theBarIsOneLabelledElement() {
        let probe = ViewProbe(real())
        let bar = probe.attachments.first { $0.label == Samples.openingLoadingLabel }
        #expect(bar != nil)
        #expect(bar?.isHidden != true)
    }

    // Behaviour

    @Test func theButtonsAreThereAndAReturningLaunchHasOnlyBegin() {
        let first = ViewProbe(real())
        #expect(first.buttons.count == 2)
        #expect(first.button(titled: Samples.openingBegin) != nil)
        let returning = ViewProbe(real(firstTime: false))
        #expect(returning.buttons.count == 1)
        #expect(returning.button(titled: Samples.openingBegin) != nil)
    }

    @Test func eachActionRunsItsOwnClosure() {
        var begins = 0
        var welcomes = 0
        SplashAction(title: "x", perform: { begins += 1 }).perform()
        #expect((begins, welcomes) == (1, 0))
        SplashAction(title: "y", perform: { welcomes += 1 }).perform()
        #expect((begins, welcomes) == (1, 1))
    }

    // Size and contrast

    @Test func theBeginButtonIsAtLeast56PointsTallAtBothWidths() {
        for width in [SnapshotDevice.iPhone17.width, SnapshotDevice.iPhoneSE.width] {
            let begin = HostedSize.size(
                of: VerbatimPillButton(title: Samples.openingBegin, action: {}), width: width
            ).height
            #expect(begin >= 56, "begin is \(begin) pt tall")
        }
    }

    @Test func textMeetsContrastOnBlack() {
        #expect(Contrast.ratio(SplashMetrics.gold, SplashMetrics.black) >= 4.5)
        #expect(Contrast.ratio(SplashMetrics.mutedOnBlack, SplashMetrics.black) >= 4.5)
        #expect(Contrast.ratio(SplashMetrics.onBlack, SplashMetrics.black) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Text.onDark, UsoolColor.Green.s700) >= 4.5)  // the begin button
    }

    // No word breaks in the middle at AX5 on 375 pt

    private func wordLayout(dedication: String, begin: String, welcome: String) -> some View {
        SplashDedicationLayout(
            bismillah: Samples.openingBismillah, wordmark: "x", dedication: dedication,
            sadaqahJariyah: Samples.openingSadaqahJariyah, loadingLabel: "x",
            begin: SplashAction(title: begin, perform: {}), firstTime: SplashAction(title: welcome, perform: {}),
            reduceMotion: true
        )
    }

    @Test func theWidestWordOfEachSentenceStaysWholeAtAX5OnTheNarrowWidth() {
        let dedicationWord = WordFit.widestWord(
            in: InlineMarkup.plain(Samples.openingDedication), style: .titleM, weight: .extrabold, textSize: .ax5
        ).word
        let beginWord = WordFit.widestWord(in: Samples.openingBegin, style: .bodyL, weight: .bold, textSize: .ax5).word
        let welcomeWord = WordFit.widestWord(
            in: InlineMarkup.plain(Samples.openingFirstTime), style: .bodyS, weight: .extrabold, textSize: .ax5
        ).word
        let dedicationGrowth = WordFit.heightGrowth(ofWord: dedicationWord) {
            wordLayout(dedication: $0, begin: "x", welcome: "x")
        }
        let beginGrowth = WordFit.heightGrowth(ofWord: beginWord) {
            wordLayout(dedication: "x", begin: $0, welcome: "x")
        }
        let welcomeGrowth = WordFit.heightGrowth(ofWord: welcomeWord) {
            wordLayout(dedication: "x", begin: "x", welcome: $0)
        }
        #expect(dedicationGrowth == 0)
        #expect(beginGrowth == 0)
        #expect(welcomeGrowth == 0)
    }

    @Test func aWordWiderThanTheViewDoesGrowIt() {  // positive control for the test above
        let wide = String(repeating: "W", count: 60)
        let growth = WordFit.heightGrowth(ofWord: wide) { wordLayout(dedication: $0, begin: "x", welcome: "x") }
        #expect(growth > 0)
    }
}
