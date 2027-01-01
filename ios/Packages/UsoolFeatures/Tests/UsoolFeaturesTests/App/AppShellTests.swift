import Foundation
import Testing
import UsoolDomain
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

// G3-01: typed routes, the root phases, the launch arguments and the copy lookup.

@MainActor
@Suite("AppNavigator")
struct AppNavigatorTests {
    @Test func startsOnTodayWithEmptyStacks() {
        let navigator = AppNavigator()
        #expect(navigator.selectedTab == .today)
        for tab in UsoolTab.allCases {
            #expect(navigator.path(for: tab).isEmpty)
        }
        #expect(navigator.cover == nil)
    }

    @Test func openPushesOntoTheSelectedTabOnly() {
        let navigator = AppNavigator()
        navigator.select(.path)
        navigator.open(.lesson(id: "3.3"))
        navigator.open(.checkIn(lessonId: "3.3"))
        #expect(navigator.path(for: .path) == [.lesson(id: "3.3"), .checkIn(lessonId: "3.3")])
        #expect(navigator.path(for: .today).isEmpty)
    }

    @Test func switchingTabsKeepsEachStack() {
        let navigator = AppNavigator()
        navigator.open(.circle)
        navigator.select(.words)
        navigator.open(.names)
        navigator.select(.today)
        #expect(navigator.path(for: .today) == [.circle])
        #expect(navigator.path(for: .words) == [.names])
    }

    /// PRD §4.2: the `prayerTimes` lesson (3.7) opens the Prayer tab with the lesson footer, not a pushed lesson.
    @Test func thePrayerTimesLessonOpensThePrayerTab() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lessons.first { $0.template == .prayerTimes })
        let navigator = AppNavigator()
        navigator.use(store)
        navigator.select(.path)
        navigator.open(.lesson(id: lesson.id))
        #expect(navigator.selectedTab == .prayer)
        #expect(navigator.path(for: .path).isEmpty)
        #expect(navigator.path(for: .prayer).isEmpty)
    }

    /// G3-07: the next or previous lesson takes the current lesson's place, so back still returns to the Path.
    @Test func aLessonCanBeReplacedInPlaceAndBackPopsOne() throws {
        let store = try PackFixture.store()
        let navigator = AppNavigator()
        navigator.use(store)
        navigator.select(.path)
        navigator.open(.lesson(id: "1.1"))
        navigator.replaceTop(with: .lesson(id: "1.2"))
        #expect(navigator.path(for: .path) == [.lesson(id: "1.2")])
        navigator.open(.checkIn(lessonId: "1.2"))
        navigator.back()
        #expect(navigator.path(for: .path) == [.lesson(id: "1.2")])
        navigator.back()
        navigator.back()
        #expect(navigator.path(for: .path).isEmpty, "back on a tab's root does nothing")
        navigator.replaceTop(with: .lesson(id: "2.1"))
        #expect(navigator.path(for: .path) == [.lesson(id: "2.1")], "with nothing to replace it is pushed")
    }

    /// Replacing with the prayer-times lesson goes to the Prayer tab and takes the lesson it replaced off the stack.
    @Test func replacingWithThePrayerTimesLessonOpensThePrayerTab() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lessons.first { $0.template == .prayerTimes })
        let navigator = AppNavigator()
        navigator.use(store)
        navigator.select(.path)
        navigator.open(.lesson(id: "1.1"))
        navigator.replaceTop(with: .lesson(id: lesson.id))
        #expect(navigator.selectedTab == .prayer)
        #expect(navigator.path(for: .path).isEmpty)
    }

    /// Before the pack is loaded no lesson is special.
    @Test func withoutThePackEveryLessonIsPushed() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lessons.first { $0.template == .prayerTimes })
        let navigator = AppNavigator()
        navigator.open(.lesson(id: lesson.id))
        #expect(navigator.path(for: .today) == [.lesson(id: lesson.id)])
    }

    @Test func theTabBarShowsOnTabRootsAndTheNamesOnly() {
        let navigator = AppNavigator()
        #expect(navigator.showsTabBar)
        navigator.select(.words)
        navigator.open(.names)
        #expect(navigator.showsTabBar)
        navigator.open(.lesson(id: "2.1"))
        #expect(!navigator.showsTabBar)
        navigator.select(.heart)
        #expect(navigator.showsTabBar)
        let barless: [AppRoute] = [
            .qiblah, .circle, .checkIn(lessonId: "1.3"), .schoolsCompare(part: 1), .settings(section: nil),
        ]
        for route in barless {
            navigator.setPath([route], for: .heart)
            #expect(!navigator.showsTabBar, "\(route)")
        }
    }

    @Test func largeStepsIsAFullScreenCoverNotAPush() {
        let navigator = AppNavigator()
        navigator.present(.largeSteps)
        #expect(navigator.cover == .largeSteps)
        #expect(navigator.path(for: .today).isEmpty)
        navigator.dismissCover()
        #expect(navigator.cover == nil)
    }

    /// The views bind by key path (`$navigator.selectedTab`, `$navigator.stacks[tab]`), not with closures, so no
    /// main-actor state is read from a `Sendable` closure (Xcode 26.6 rejects that).
    @Test func tabAndStacksAreWritableByKeyPath() {
        let navigator = AppNavigator()
        navigator[keyPath: \.selectedTab] = .heart
        navigator[keyPath: \.stacks[.heart]] = [.circle]
        #expect(navigator.selectedTab == .heart)
        #expect(navigator.path(for: .heart) == [.circle])
        #expect(navigator.stacks[.today].isEmpty)
    }

    @Test func settingThePathReplacesTheStack() {
        let navigator = AppNavigator()
        navigator.open(.circle)
        navigator.setPath([], for: .today)
        #expect(navigator.path(for: .today).isEmpty)
    }
}

/// Every PRD §4.2 destination is a typed route or cover; none is a string.
@Suite("AppRoute")
struct AppRouteTests {
    @Test func everyPushedDestinationOfPRDSection42() {
        let routes: [AppRoute] = [
            .lesson(id: "1.3"), .checkIn(lessonId: "1.3"), .qiblah, .names, .word(setId: "belief", wordId: "iman"),
            .schoolsCompare(part: 1), .schoolsCompare(part: 2), .circle, .settings(section: nil),
            .settings(section: .privacy),
        ]
        #expect(Set(routes).count == routes.count)
    }

    @Test func settingsSectionsFollowPRDSection617() {
        #expect(SettingsSection.allCases == [.prayerTimes, .learning, .zakah, .privacy, .about])
    }

    @Test func toursForEveryStartPoint() {
        let phases = PathProgress.StartPoint.allCases.map(AppRootModel.Phase.tour)
        #expect(Set(phases.map(String.init(describing:))).count == 3)
    }
}

@MainActor
@Suite("AppRootModel")
struct AppRootModelTests {
    private let start = ContinuousClock.now

    @Test func coldLaunchShowsTheOpeningOverNothing() {
        let model = AppRootModel()
        #expect(model.isShowingOpening)
        #expect(model.phase == nil)
    }

    @Test func firstLaunchGoesToWelcomeThenTourThenTabs() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: true)
        #expect(!model.isShowingOpening)
        #expect(model.phase == .welcome)
        model.welcomeFinished(startPoint: .months)
        #expect(model.phase == .tour(.months))
        model.tourFinished()
        #expect(model.phase == .tabs)
    }

    /// G3-04: "?" on Today replays the tour from its first stop, then lands on the tabs again.
    @Test func theTourCanBeReplayedFromTheTabs() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: false)
        model.replayTour(startPoint: .refresh)
        #expect(model.phase == .tour(.refresh))
        model.tourFinished()
        #expect(model.phase == .tabs)
    }

    @Test func laterLaunchGoesStraightToTabs() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: false)
        #expect(model.phase == .tabs)
    }

    @Test func resumeAfterThirtyMinutesShowsTheOpeningAgainOverTheSameScreen() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: false)
        model.didEnterBackground(at: start)
        model.didBecomeActive(at: start + .seconds(30 * 60))
        #expect(model.isShowingOpening)
        model.openingFinished(firstLaunch: false)
        #expect(model.phase == .tabs)
        #expect(!model.isShowingOpening)
    }

    @Test func resumeWithinThirtyMinutesDoesNotShowItTwice() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: false)
        model.didEnterBackground(at: start)
        model.didBecomeActive(at: start + .seconds(30 * 60 - 1))
        #expect(!model.isShowingOpening)
    }

    /// An Opening shown again in the middle of Welcome returns to Welcome, answers and all.
    @Test func resumeDuringWelcomeKeepsWelcome() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: true)
        model.didEnterBackground(at: start)
        model.didBecomeActive(at: start + .seconds(31 * 60))
        model.openingFinished(firstLaunch: true)
        #expect(model.phase == .welcome)
    }

    @Test func becomingActiveWithoutABackgroundTimeChangesNothing() {
        let model = AppRootModel()
        model.openingFinished(firstLaunch: false)
        model.didBecomeActive(at: start)
        #expect(!model.isShowingOpening)
    }
}

@Suite("LaunchOptions")
struct LaunchOptionsTests {
    @Test func aOneShotFiresOnceWhenArmedAndNeverWhenNot() {
        let armed = OneShot(armed: true)
        #expect(armed.fire())
        #expect(!armed.fire())
        #expect(!OneShot(armed: false).fire())
    }

    @Test func noArgumentsMeansTheRealApp() {
        let options = LaunchOptions(arguments: ["Usool"])
        #expect(options == LaunchOptions())
        #expect(!options.storeInMemory)
        #expect(options.seed == nil)
        #expect(options.fixedNow == nil)
        #expect(!options.holdsOpening)
        #expect(!options.failsFirstStartup)
    }

    @Test func readsTheUITestSwitches() throws {
        let options = LaunchOptions(arguments: [
            "Usool", "-usool-in-memory-store", "-usool-seed", "returning", "-usool-now", "2026-11-29T15:00:00-05:00",
            "-usool-opening-hold", "-usool-fail-first-startup",
        ])
        #expect(options.storeInMemory)
        #expect(options.holdsOpening)
        #expect(options.failsFirstStartup)
        #expect(options.seed == .returning)
        let expected = try Date("2026-11-29T20:00:00Z", strategy: .iso8601)
        #expect(options.fixedNow == expected)
    }

    @Test func ignoresAnUnknownSeedOrABadDate() {
        let options = LaunchOptions(arguments: ["Usool", "-usool-seed", "nobody", "-usool-now", "soon"])
        #expect(options.seed == nil)
        #expect(options.fixedNow == nil)
    }

    @Test func readsTheNotificationLocationAndPlaceSwitches() {
        let options = LaunchOptions(arguments: [
            "Usool", "-usool-notifications", "ask", "-usool-location", "toronto", "-usool-places",
        ])
        #expect(options.notifications == .ask)
        #expect(options.scriptedLocation && options.scriptedPlaces)
        let real = LaunchOptions(arguments: ["Usool", "-usool-notifications", "maybe", "-usool-location", "paris"])
        #expect(real.notifications == nil && !real.scriptedLocation)
    }

    @Test func aSwitchWithNoValueIsIgnored() {
        #expect(LaunchOptions(arguments: ["Usool", "-usool-seed"]).seed == nil)
    }

    @Test func readsAScriptedHeadingOrNoCompass() {
        let scripted = LaunchOptions(arguments: ["Usool", "-usool-heading", "30,45.5,54"])
        #expect(scripted.headings == [30, 45.5, 54])
        #expect(!scripted.hasNoCompass)
        #expect(LaunchOptions(arguments: ["Usool", "-usool-no-compass"]).hasNoCompass)
        #expect(LaunchOptions(arguments: ["Usool", "-usool-heading", "north"]).headings == nil)
        #expect(LaunchOptions(arguments: ["Usool"]).headings == nil)
    }

    @Test func readsAScriptedNisab() {
        let scripted = LaunchOptions(arguments: ["Usool", "-usool-nisab", "14223.36,1192.01"])
        #expect(scripted.nisab == LaunchOptions.Nisab(
            gold: Decimal(string: "14223.36")!, silver: Decimal(string: "1192.01")!
        ))
        #expect(LaunchOptions(arguments: ["Usool", "-usool-nisab", "gold"]).nisab == nil)
        #expect(LaunchOptions(arguments: ["Usool", "-usool-nisab", "1,2,3"]).nisab == nil)
        #expect(LaunchOptions(arguments: ["Usool"]).nisab == nil)
    }

    @Test func readsAScriptedDirectory() {
        #expect(LaunchOptions(arguments: ["Usool", "-usool-directory", "near"]).directory == .near)
        let none = LaunchOptions(arguments: ["Usool", "-usool-directory", "none"])
        #expect(none.directory == LaunchOptions.Directory.none)
        #expect(LaunchOptions(arguments: ["Usool", "-usool-directory", "far"]).directory == nil)
        #expect(LaunchOptions(arguments: ["Usool"]).directory == nil)
    }
}

@Suite("AppCopy")
struct AppCopyTests {
    @Test func readsTheAppCatalog() throws {
        let copy = try CatalogFixture.copy()
        #expect(copy.has("opening.begin"))
        #expect(copy("opening.begin") == CatalogFixture.value(of: "opening.begin"))
    }

    @Test func fillsNamedPlaceholders() throws {
        let copy = try CatalogFixture.copy()
        let template = try #require(CatalogFixture.value(of: "welcome.stepLabel"))
        #expect(template.contains("{n}"))
        #expect(copy("welcome.stepLabel", ["n": "2"]) == template.replacingOccurrences(of: "{n}", with: "2"))
    }

    /// A missing key shows the key, so a gap is visible in a test or a snapshot, never silently blank.
    @Test func aMissingKeyReturnsTheKey() throws {
        let copy = try CatalogFixture.copy()
        #expect(!copy.has("nothing.here"))
        #expect(copy("nothing.here") == "nothing.here")
    }
}
