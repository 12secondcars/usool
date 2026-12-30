import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("TourStartList")
struct TourStartListTests {
    private typealias Samples = OnboardingSamples

    private static let profile = Samples.tourProfiles[0]

    private func list(
        _ profile: OnboardingSamples.TourProfileSample = TourStartListTests.profile,
        taps: Reported<[Int]>? = nil
    ) -> TourStartList {
        TourStartList(
            heading: profile.startLabel,
            lessons: profile.startTitles.enumerated().map { index, title in
                TourStartList.Lesson(title: title, action: { taps?.value.append(index) })
            }
        )
    }

    private func screen(_ profile: OnboardingSamples.TourProfileSample = TourStartListTests.profile) -> some View {
        list(profile).padding(UsoolSpace.scale[10])
    }

    // Snapshots

    @Test(arguments: 0..<3)
    func eachProfileAtDefaultAndAX3OnBothWidths(index: Int) {
        assertSnapshot(
            of: screen(Samples.tourProfiles[index]), name: "tourstartlist_\(Samples.tourProfiles[index].id)",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func aPressedRowAtDefaultOnBothWidths() {
        assertSnapshot(
            of: VStack(spacing: UsoolSpace.scale[3]) {
                TourStartListRowFace(
                    number: 1, count: 3, title: Self.profile.startTitles[0], isPressed: true
                )
                TourStartListRowFace(
                    number: 2, count: 3, title: Self.profile.startTitles[1], isPressed: false
                )
            }
            .padding(UsoolSpace.scale[10]),
            name: "tourstartlist_pressed", sizes: [.standard], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test(arguments: 0..<3)
    func holdsAtAX5OnBothWidths(index: Int) {
        assertSnapshot(
            of: screen(Samples.tourProfiles[index]), name: "tourstartlist_\(Samples.tourProfiles[index].id)",
            sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func tappingARowRunsOnlyThatRowsClosure() {
        let taps = Reported<[Int]>([])
        let list = list(taps: taps)
        list.open(1)
        #expect(taps.value == [1])
        list.open(0)
        list.open(2)
        #expect(taps.value == [1, 0, 2])
    }

    @Test func aNumberThatIsNotARowDoesNothing() {
        let taps = Reported<[Int]>([])
        let list = list(taps: taps)
        list.open(7)
        list.open(-1)
        #expect(taps.value.isEmpty)
    }

    @Test func rowsAreNumberedFromOneInTheOrderGiven() {
        #expect(list().rowNumbers == [1, 2, 3])
    }

    @Test func aListWithNoLessonsDrawsNothing() {
        let empty = TourStartList(heading: Self.profile.startLabel, lessons: [])
        #expect(empty.isEmpty)
        #expect(fittedSize(of: empty, width: 375).height == 0)
        // Positive control: with lessons it has a height.
        #expect(fittedSize(of: list(), width: 375).height > 44)
    }

    // Accessibility

    // Read from the hosted view's accessibility elements: the list is a heading and one button per lesson. The
    // number badge and the chevron are decoration, so they add no element of their own.
    @Test func eachRowIsOneButtonReadingTheTitleThenItsPlaceInTheList() throws {
        let nodes = accessibilityNodes(of: list())
        #expect(nodes.count == 1 + Self.profile.startTitles.count, "elements: \(nodes.map { $0.label ?? "nil" })")
        for (index, title) in Self.profile.startTitles.enumerated() {
            let row = try #require(nodes.first { $0.label == title }, "no element reads \(title)")
            #expect(row.value == "\(index + 1) of \(Self.profile.startTitles.count)")
            #expect(row.traits.contains(.button), "\(title) is not a button")
            #expect(!row.traits.contains(.header))
        }
    }

    @Test func theHeadingIsTheOnlyHeadingAndNotAButton() throws {
        let nodes = accessibilityNodes(of: list())
        let heading = try #require(nodes.first { $0.label == Self.profile.startLabel }, "no element reads the heading")
        #expect(heading.traits.contains(.header))
        #expect(!heading.traits.contains(.button))
        #expect(nodes.filter { $0.traits.contains(.header) }.count == 1)
    }

    @Test func aRowOpensItsLessonWhenActivated() {
        // Hosted with a real activation: the rows are Buttons, so VoiceOver's double tap runs the closure.
        let taps = Reported<[Int]>([])
        AutomationFlag.whileEnabled {
            let (window, controller) = hostedController(list(taps: taps), width: 375)
            defer { window?.isHidden = true }
            controller.view.layoutIfNeeded()
            let accepted = activateAccessibilityElement(labelled: Self.profile.startTitles[1], in: controller.view)
            #expect(accepted, "the row was not found or did not accept the activation")
            // Control: an element that is not there is reported, not silently accepted.
            #expect(!activateAccessibilityElement(labelled: "no such row", in: controller.view))
        }
        #expect(taps.value == [1])
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func eachRowIsAtLeast44PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        for title in Self.profile.startTitles {
            let fitted = fittedSize(
                of: TourStartListRowFace(number: 1, count: 3, title: title, isPressed: false), width: 375,
                textSize: size
            )
            #expect(fitted.height >= 44, "\(title) at \(size): \(fitted)")
            #expect(fitted.width == 375, "\(title) at \(size): \(fitted)")
        }
    }

    // Measured: with the longest real title, no word is broken and nothing is cut off at AX5 on 375.

    private var everyRealTitle: [String] { Samples.tourProfiles.flatMap(\.startTitles) }

    @Test func noWordOfARealTitleIsBrokenAtAX5On375() {
        let available = 375 - 2 * UsoolSpace.scale[10]
        for title in everyRealTitle {
            for word in OnboardingMeasure.words(title) {
                // One row holding only this word, at its natural width: the room the word needs.
                let needed = fittedSize(
                    of: TourStartListRowFace(number: 1, count: 3, title: word, isPressed: false).fixedSize(),
                    width: 4000, textSize: .ax5
                ).width
                #expect(needed <= available, "\(word) in \(title) needs \(needed) pt of \(available)")
            }
        }
        // Positive control: the measurement tells a narrow room from a wide one. It measures the title text alone
        // (the row's layout changes at accessibility sizes, so a whole row would not scale like the text does):
        // the widest word grows 2.85 times from default to AX5, so 2.5 separates applied from not applied (1.0).
        let widest = everyRealTitle.flatMap(OnboardingMeasure.words).max { $0.count < $1.count } ?? ""
        func title(_ size: SnapshotTextSize) -> CGFloat {
            OnboardingMeasure.width(of: widest, style: .bodyS, weight: .bold, textSize: size)
        }
        #expect(title(.ax5) > title(.standard) * 2.5, "AX5 \(title(.ax5)), default \(title(.standard))")
    }

    /// The chevron is the frame's: a 4 by 8 pt stroke in a 16 pt box (TourBody.dc.html:183), not a 14 pt symbol.
    @Test func theChevronIsTheFramesSizeAndGreen() throws {
        let drawn = try #require(
            PixelProbe(
                TourStartListRowFace(number: 1, count: 3, title: Self.profile.startTitles[0], isPressed: false)
            )
        )
        let ink = try #require(
            drawn.box(of: .init(UsoolColor.Green.s700), tolerance: 12, inColumnsFrom: drawn.pointSize.width - 40)
        )
        // 8 pt tall (the path is 12 of 24 units in a 16 pt box) plus the stroke's round caps: 9.3 pt. The earlier
        // symbol was 14 pt tall, which this range rejects.
        #expect(ink.height >= 7.5 && ink.height <= 10.5, "chevron \(ink)")
        #expect(ink.width >= 3.5 && ink.width <= 6.5, "chevron \(ink)")
    }

    @Test func theLongestRealTitleWrapsAndTheRowGrowsWithItAtAX5() {
        let longest = everyRealTitle.max { $0.count < $1.count } ?? ""
        let width = 375 - 2 * UsoolSpace.scale[10]
        let small = fittedSize(
            of: TourStartListRowFace(number: 1, count: 3, title: longest, isPressed: false), width: width,
            textSize: .standard
        )
        let large = fittedSize(
            of: TourStartListRowFace(number: 1, count: 3, title: longest, isPressed: false), width: width,
            textSize: .ax5
        )
        #expect(large.width <= width + 0.5)
        #expect(large.height > small.height * 2, "\(small) then \(large)")
    }

    // Design, read from what is drawn

    @Test func theBadgeIsGreen700AndTheRowIsWhiteWithTheDefaultBorder() throws {
        let drawn = try #require(
            PixelProbe(
                TourStartListRowFace(
                    number: 1, count: 3, title: Self.profile.startTitles[0], isPressed: false
                )
            )
        )
        let middle = drawn.pointSize.height / 2
        // Left edge: the border; just inside it: the card.
        #expect(drawn.color(x: 0.5, y: middle).distance(to: .init(UsoolColor.Border.default)) <= 2)
        #expect(drawn.color(x: 4, y: middle).distance(to: .init(UsoolColor.Surface.card)) <= 2)
        // The badge sits inside the row's padding.
        let badge = drawn.color(x: UsoolSpace.scale[5] + 4, y: middle - 8)
        #expect(badge.distance(to: .init(UsoolColor.Green.s700)) <= 2, "badge \(badge)")
    }

    @Test func aPressedRowIsDimmedTo82Percent() throws {
        func face(_ pressed: Bool) -> TourStartListRowFace {
            TourStartListRowFace(number: 1, count: 3, title: Self.profile.startTitles[0], isPressed: pressed)
        }
        let resting = try #require(PixelProbe(face(false)))
        let pressed = try #require(PixelProbe(face(true)))
        let middle = resting.pointSize.height / 2
        let badgeLeft = UsoolSpace.scale[5] + 4
        let expected = PixelProbe.RGB(UsoolColor.Green.s700)
            .blended(UsoolMotion.pressOpacity, over: .init(UsoolColor.Surface.card))
        let drawn = pressed.color(x: badgeLeft, y: middle - 8)
        #expect(drawn.distance(to: expected) <= 4, "\(drawn) expected \(expected)")
        #expect(resting.color(x: badgeLeft, y: middle - 8).distance(to: drawn) > 10)
    }

    // The shape the press and focus ring follow is the shape the row is drawn in.
    @Test func theRowIsDrawnInTheShapeThePressAndFocusRingFollow() throws {
        let drawn = try #require(
            PixelProbe(
                TourStartListRowFace(number: 1, count: 3, title: Self.profile.startTitles[0], isPressed: false),
                background: .black
            )
        )
        func shape(_ radius: CGFloat) -> some View {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.white)
                .frame(width: drawn.pointSize.width, height: drawn.pointSize.height)
        }
        let follow = try #require(PixelProbe(shape(TourStartList.cornerRadius), background: .black))
        #expect(drawn.cornerDifference(from: follow, cornerSize: 10) <= 4)
        let other = try #require(PixelProbe(shape(4), background: .black))
        #expect(drawn.cornerDifference(from: other, cornerSize: 10) > 20)
    }
}
