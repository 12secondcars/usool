import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("TourOverlay")
struct TourOverlayTests {
    typealias Samples = OnboardingSamples
    typealias Overlay = TourOverlay<EmptyView>

    static var profiles: [OnboardingSamples.TourProfileSample] { Samples.tourProfiles }

    func overlay(
        profile: Int = 0, position: Int = 3, lessonCount: Int = Samples.lessonCount,
        interactive: Bool = false, taps: Reported<[String]>? = nil
    ) -> Overlay {
        let stops = Self.profiles[profile].stops
        return TourOverlay(
            stop: TourStop(stops[position - 1]), position: position, count: stops.count, lessonCount: lessonCount,
            header: Samples.tourHeader(position: position, count: stops.count),
            skipTitle: Samples.placeholderSkip, onSkip: { taps?.value.append("skip") },
            backTitle: Samples.placeholderBack, onBack: { taps?.value.append("back") },
            nextTitle: Samples.placeholderNext, onNext: { taps?.value.append("next") },
            onSelectTab: interactive ? { taps?.value.append("tab:\($0.rawValue)") } : nil
        )
    }

    func screen(profile: Int = 0, position: Int, lessonCount: Int = Samples.lessonCount) -> some View {
        Overlay.sample(profile: profile, position: position, lessonCount: lessonCount)
    }

    // Snapshots

    @Test(arguments: 1...8)
    func eachStopOfTheFirstProfileAtDefaultAndAX3OnBothWidths(position: Int) {
        assertSnapshot(
            of: position == 8 ? AnyView(TourOverlayFinishSample(profile: 0)) : AnyView(screen(position: position)),
            name: "touroverlay_stop\(position)", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test(arguments: [1, 2])
    func theOtherTwoProfilesAtTheirPathStop(profile: Int) {
        assertSnapshot(
            of: screen(profile: profile, position: 3), name: "touroverlay_profile\(profile)_stop3",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func aDifferentLessonCountChangesOnlyTheNumberGiven() {
        assertSnapshot(
            of: screen(position: 3, lessonCount: 3), name: "touroverlay_count3_stop3", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func theFinishStopOfTheOtherProfilesWithTheirStartLists() {
        for profile in [1, 2] {
            assertSnapshot(
                of: TourOverlayFinishSample(profile: profile), name: "touroverlay_profile\(profile)_stop8",
                sizes: [.standard], devices: [.iPhone17, .iPhoneSE]
            )
        }
    }

    @Test func pressedNextAndSkipAtDefaultOnBothWidths() {
        assertSnapshot(
            of: VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                PressableSurfaceChrome(cornerRadius: UsoolRadius.s, isPressed: true) {
                    TourSkipButton(title: Samples.placeholderSkip, action: {})
                }
                OnboardingActionFace(
                    title: Samples.placeholderNext, variant: .primary, trailingSymbol: "arrow.right",
                    isPressed: true, isEnabled: true
                )
            }
            .padding(UsoolSpace.scale[10]),
            name: "touroverlay_pressed", sizes: [.standard], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Every stop at AX5 on both widths, whole. The tallest is stop 8 with its start list at 2451 pt on 375 pt (7352 px
    // at 3x), under the renderer's 8192 px (measured in `theFinishStopWithItsStartListAtAX5IsUnderTheRenderersLimit`),
    // so stop 8 is drawn with its start list like the default and AX3 snapshots.
    @Test(arguments: 1...8)
    func holdsAtAX5OnBothWidths(position: Int) {
        assertSnapshot(
            of: position == 8 ? AnyView(TourOverlayFinishSample(profile: 0)) : AnyView(screen(position: position)),
            name: "touroverlay_ax5_stop\(position)", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // The lesson count is an input

    private func digitRuns(_ text: String) -> [String] {
        text.split(whereSeparator: { !$0.isNumber }).map(String.init)
    }

    @Test(arguments: [49, 3, 7])
    func thePathStopShowsTheCountItIsGivenAndNoOtherNumber(count: Int) {
        for profile in 0..<3 {
            let drawn = overlay(profile: profile, position: 3, lessonCount: count)
            let words = ([drawn.drawnBody] + drawn.drawnTips).joined(separator: " ")
            #expect(digitRuns(words) == [String(count)], "profile \(profile): \(words)")
            #expect(!words.contains("52"))
        }
    }

    @Test func noStopOfAnyProfileEverDrawsFiftyTwo() {
        for profile in 0..<3 {
            for position in 1...8 {
                let drawn = overlay(profile: profile, position: position, lessonCount: 49)
                let all = ([drawn.drawnBody] + drawn.drawnTips).joined(separator: " ")
                #expect(!all.contains("52"), "profile \(profile) stop \(position)")
            }
        }
    }

    // A stop with no placeholder draws the same words whatever count it is handed: nothing here adds a count.
    @Test func aStopWithoutThePlaceholderIgnoresTheCount() {
        for position in [1, 2, 4, 5, 6, 7, 8] {
            let with49 = overlay(position: position, lessonCount: 49)
            let with3 = overlay(position: position, lessonCount: 3)
            #expect(with49.drawnBody == with3.drawnBody && with49.drawnTips == with3.drawnTips, "stop \(position)")
        }
    }

    @Test func theCountIsDrawnOnThePathStopAndOnlyThere() throws {
        func pixels(_ position: Int, _ count: Int) throws -> PixelProbe {
            try #require(PixelProbe(screen(position: position, lessonCount: count)))
        }
        // Positive control: the path stop changes with the count.
        #expect(try pixels(3, 49).differingShare(from: pixels(3, 3)) > 0.0005)
        // Every other stop is identical whatever the count.
        for position in [1, 2, 4, 5, 6, 7] {
            #expect(try pixels(position, 49).differingShare(from: pixels(position, 3)) == 0, "stop \(position)")
        }
    }

    @Test func theOverlayHoldsNoCountOfItsOwn() {
        let filled = Overlay.resolve("Seven stages and {lessonCount} lessons", lessonCount: 12)
        #expect(filled == "Seven stages and 12 lessons")
        #expect(Overlay.resolve("No placeholder, 99 Names", lessonCount: 12) == "No placeholder, 99 Names")
        #expect(Overlay.resolve("{lessonCount} and {lessonCount}", lessonCount: 0) == "0 and 0")
    }

    @Test func theStopsAreEightAndComeFromTheCaller() {
        for profile in Self.profiles {
            #expect(profile.stops.count == 8)
        }
        #expect(Overlay.spokenPosition(8, count: 8, locale: Locale(identifier: "en")) == "Step 8 of 8")
    }

    // Three profiles, one component: the profile's own text reaches the screen.

    @Test func eachProfilesIntroAndFinishStopsAreDrawnFromTheirOwnWords() throws {
        let first = try #require(PixelProbe(screen(profile: 0, position: 1)))
        let second = try #require(PixelProbe(screen(profile: 1, position: 1)))
        let third = try #require(PixelProbe(screen(profile: 2, position: 1)))
        #expect(first.differingShare(from: second) > 0.001)
        #expect(second.differingShare(from: third) > 0.001)
        // Positive control: the same profile twice is identical.
        let again = try #require(PixelProbe(screen(profile: 0, position: 1)))
        #expect(first.differingShare(from: again) == 0)
    }

    // Behaviour

    @Test func skipBackNextAndATabRunTheirClosures() {
        let taps = Reported<[String]>([])
        let overlay = overlay(interactive: true, taps: taps)
        overlay.skipTapped()
        overlay.backTapped()
        overlay.nextTapped()
        overlay.tabTapped(.prayer)
        #expect(taps.value == ["skip", "back", "next", "tab:prayer"])
    }

    @Test func aStripWithNoClosureIsAPictureAndRunsNothing() {
        let taps = Reported<[String]>([])
        let picture = overlay(interactive: false, taps: taps)
        picture.tabTapped(.words)
        #expect(taps.value.isEmpty)
    }

    @Test func backIsOfferedAfterTheFirstStopAndSkipUntilTheLast() {
        #expect(!Overlay.showsBack(position: 1))
        #expect(Overlay.showsBack(position: 2))
        #expect(Overlay.showsSkip(position: 1, count: 8))
        #expect(Overlay.showsSkip(position: 7, count: 8))
        #expect(!Overlay.showsSkip(position: 8, count: 8))
    }

    @Test func theSegmentsFilledAreThoseUpToAndIncludingTheCurrentStop() {
        #expect(Overlay.filledSegments(position: 1, count: 8) == 1)
        #expect(Overlay.filledSegments(position: 5, count: 8) == 5)
        #expect(Overlay.filledSegments(position: 8, count: 8) == 8)
        #expect(Overlay.filledSegments(position: 12, count: 8) == 8)
        #expect(Overlay.filledSegments(position: -3, count: 8) == 0)
    }

    @Test func theTabHighlightedIsTheStopsTab() {
        let stops = Self.profiles[0].stops.map { TourStop($0) }
        #expect(stops.map(\.highlightedTab) == [nil, .today, .path, .prayer, .words, .heart, nil, nil])
    }

    // What the announcement says is composed by one function; that the overlay sends it, and that the elements,
    // headings and Reduce Motion are wired, is tested on the hosted view in TourOverlayAccessibilityTests.
    @Test func theAnnouncementIsTheTitleThenTheParagraphWithTheCountFilledIn() throws {
        let stop = TourStop(Self.profiles[0].stops[2])
        let announced = Overlay.announcement(for: stop, lessonCount: 49)
        let body = stop.body.replacingOccurrences(of: "{lessonCount}", with: "49")
        #expect(String(announced.characters) == "\(stop.title). \(body)")
        #expect(stop.body.contains("{lessonCount}"), "the path stop is the one with the placeholder")
        #expect(!String(announced.characters).contains("{"))
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyTargetIsAtLeast44PointsTall(size: SnapshotTextSize) {
        let skip = fittedSize(
            of: TourSkipButton(title: Samples.placeholderSkip, action: {}), width: 375, textSize: size
        )
        #expect(skip.height >= 44, "skip at \(size): \(skip)")
        let strip = fittedSize(of: TourTabStrip(highlighted: .path, onSelect: { _ in }), width: 375, textSize: size)
        #expect(strip.height >= 78, "strip at \(size): \(strip)")
        let next = fittedSize(
            of: OnboardingActionFace(
                title: Samples.placeholderNext, variant: .primary, trailingSymbol: "arrow.right", isPressed: false,
                isEnabled: true
            ),
            width: 375, textSize: size
        )
        #expect(next.height >= 56)
    }
}
