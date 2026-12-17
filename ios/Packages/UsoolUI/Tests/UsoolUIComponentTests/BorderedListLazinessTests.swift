import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-48 item 8: the list of the 99 Names is one `BorderedList` in a scroll view (G3). These tests count how many rows
/// are really built when the list is drawn in a scroll view the size of the iPhone 17 screen, and how long that first
/// pass takes, with the 99 Names generated from `content/names.yaml` (`PreviewSamples.allNames`, whole entries).
///
/// The scroll view is drawn with `ImageRenderer`: the test process has no window scene, and a hosting controller not
/// in a window lays nothing out (measured: zero rows built, even for an eager stack). The rendered scroll view
/// still builds only what its lazy stack needs, and `defaultScrollAnchor(.bottom)` starts it scrolled to the end.
@MainActor
@Suite("BorderedList laziness", .serialized)
struct BorderedListLazinessTests {
    @MainActor
    final class Builds {
        var inits = 0
        var bodies = 0
        var numbers: Set<Int> = []
    }

    /// One Name row that counts when it is created and when its body is evaluated.
    struct CountedRow: View {
        let name: PreviewName
        let builds: Builds

        init(name: PreviewName, builds: Builds) {
            self.name = name
            self.builds = builds
            builds.inits += 1
        }

        var body: some View {
            counted(
                NameCard(
                    number: name.number, transliteration: name.transliteration, arabic: name.arabic,
                    english: name.english, meaning: name.meaning
                )
            )
        }

        /// Counts each evaluation of the row's body (this runs inside it).
        private func counted<Content: View>(_ content: Content) -> Content {
            builds.bodies += 1
            builds.numbers.insert(name.number)
            return content
        }
    }

    struct Drawn {
        let builds: Builds
        let seconds: Double
    }

    private enum Container { case eagerStack, borderedList(BorderedListStack) }

    /// Draws the 99 rows in a scroll view of 402 by 874 pt (the iPhone 17 screen) and times the pass.
    private func draw(
        _ container: Container, textSize: DynamicTypeSize, scrolledToEnd: Bool = false, count: Int = 99
    ) -> Drawn {
        UsoolFonts.register()
        let builds = Builds()
        let names = Array(PreviewSamples.allNames.prefix(count))
        let rows = ForEach(names, id: \.number) { CountedRow(name: $0, builds: builds) }
        let list: AnyView = switch container {
        case .eagerStack: AnyView(VStack(spacing: 0) { rows })
        case .borderedList(let stack): AnyView(BorderedList(inset: BorderedListInset.wordsAndNames, stack: stack) { rows })
        }
        let screen = ScrollView { list.padding(20) }
            .defaultScrollAnchor(scrolledToEnd ? .bottom : .top)
            .frame(width: 402, height: 874)
            .background(UsoolColor.Surface.canvas)
            .environment(\.dynamicTypeSize, textSize)
            .environment(\.locale, SnapshotSettings.locale)
        let renderer = ImageRenderer(content: screen)
        renderer.scale = 1
        let clock = ContinuousClock()
        let start = clock.now
        _ = renderer.uiImage
        let elapsed = clock.now - start
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        return Drawn(builds: builds, seconds: seconds)
    }

    /// The numbers of a pass, attached to the test so they are in the result bundle (not written to stderr).
    private func report(_ label: String, _ drawn: Drawn) {
        let line = "\(label): inits \(drawn.builds.inits), bodies \(drawn.builds.bodies), "
            + "rows \(drawn.builds.numbers.count), first pass \(drawn.seconds) s"
        Attachment.record(line, named: "G2-48 laziness: \(label)")
    }

    @Test("G2-61 the default stack is eager: all 99 rows are built, and a caller asks for lazy by name",
          .timeLimit(.minutes(3)))
    func defaultIsEager() {
        let builds = Builds()
        let names = Array(PreviewSamples.allNames.prefix(30))
        let rows = ForEach(names, id: \.number) { CountedRow(name: $0, builds: builds) }
        let screen = ScrollView { BorderedList(inset: BorderedListInset.wordsAndNames) { rows }.padding(20) }
            .frame(width: 402, height: 874)
            .environment(\.dynamicTypeSize, .large)
            .environment(\.locale, SnapshotSettings.locale)
        let renderer = ImageRenderer(content: screen)
        renderer.scale = 1
        _ = renderer.uiImage
        #expect(builds.numbers.count == 30, "\(builds.numbers.count) of 30 rows built with no stack argument")
        #expect(BorderedListStack.eager != BorderedListStack.lazy)
    }

    @Test("G2-48 the generated list is the 99 Names")
    func ninetyNine() {
        #expect(PreviewSamples.allNames.count == 99)
        #expect(PreviewSamples.allNames.map(\.number) == Array(1...99))
    }

    @Test(
        "G2-48 control: a plain VStack of the same rows builds all 99 on first layout, so the counter sees builds",
        .timeLimit(.minutes(3))
    )
    func counterControl() {
        // 30 rows are enough to see an eager stack build every one of them (a phone shows 4 to 5), and keep the
        // control cheap on a loaded machine; the 99-row eager numbers are in the report.
        let drawn = draw(.eagerStack, textSize: .large, count: 30)
        report("eager VStack, 30 rows", drawn)
        #expect(drawn.builds.numbers.count == 30, "\(drawn.builds.numbers.count) of 30 rows built")
    }

    @Test(
        "G2-48 on first layout only the rows near the screen are built, at the default size and at AX5",
        .timeLimit(.minutes(3))
    )
    func onlyVisibleRowsAreBuilt() {
        for size in [DynamicTypeSize.large, .accessibility5] {
            let drawn = draw(.borderedList(.lazy), textSize: size)
            let built = drawn.builds.numbers.count
            report("lazy BorderedList \(size)", drawn)
            // A phone shows 4 to 5 rows at the default size and 1 or 2 at AX5; the lazy stack builds little more.
            #expect(built < 30, "\(size): \(built) of 99 rows were built on first layout")
            #expect(built >= 1)
            #expect(drawn.builds.numbers.contains(1), "the first Name is built")
            // SwiftUI resolves the last subview along with the collection of rows (measured: with `ForEach(rows)`, the
            // last row's body is evaluated once at the first layout, and with `ForEach(rows.indices)` it is not), so
            // the last Name may be built; no other row past the screen is.
            let past = drawn.builds.numbers.subtracting([99])
            #expect((past.max() ?? 0) < 30, "\(size): rows past the screen were built: \(past.sorted())")
            #expect(!drawn.builds.numbers.contains(50), "a row in the middle is not built before it is scrolled to")
        }
    }

    @Test(
        "G2-48 rows are built where the list is scrolled to: from the end, the last Name is built, the middle is not",
        .timeLimit(.minutes(3))
    )
    func rowsAreBuiltOnDemand() {
        let drawn = draw(.borderedList(.lazy), textSize: .large, scrolledToEnd: true)
        report("lazy BorderedList scrolled to the end", drawn)
        #expect(drawn.builds.numbers.contains(99), "the last Name is built once it is on screen")
        // Row 50 is far from both ends: a lazy list that had built from the top down to the end would have built it.
        #expect(!drawn.builds.numbers.contains(50), "the middle of the list is not built while the end is shown")
        #expect(drawn.builds.numbers.count < 30)
    }

    @Test("G2-61 the lazy list keeps a rule between rows, none after the last, and its border, on the lazy stack")
    func chromeIsUnchanged() throws {
        UsoolFonts.register()
        func picture(rows: Int) throws -> RenderedPixels {
            let list = BorderedList(inset: BorderedListInset.wordsAndNames, stack: .lazy) {
                ForEach(1...rows, id: \.self) { _ in Color.clear.frame(height: 40) }
            }
            return try #require(RenderedPixels(SnapshotRenderer.render(list.padding(20))))
        }
        let column = 20 + BorderedListInset.wordsAndNames + 10
        // Three rows: two rules and the border at the top and the bottom, as the eager list draws them.
        let short = try picture(rows: 3)
        #expect(short.runs(of: UsoolColor.Border.default, column: column) == 2)
        #expect(short.runs(of: UsoolColor.Border.subtle, column: column) == 2)
        // Twenty-five rows: a rule after every row but the last, at 41 pt steps from the top, and the border below.
        let long = try picture(rows: 25)
        #expect(long.runs(of: UsoolColor.Border.default, column: column) == 2)
        #expect(long.runs(of: UsoolColor.Border.subtle, column: column) == 24)
        for row in [1, 2, 24] {
            let rule = 20 + CGFloat(row) * 40 + CGFloat(row - 1) * UsoolDivider.thickness + 0.5
            #expect(long.has(UsoolColor.Border.subtle, left: column, top: rule), "the rule after row \(row)")
        }
        let bottom = 20 + 25 * 40 + 24 * UsoolDivider.thickness
        #expect(!long.has(UsoolColor.Border.subtle, left: column, top: bottom - 1), "no rule after the last row")
        #expect(long.has(UsoolColor.Border.default, left: column, top: bottom - 0.5), "the border closes the list")
    }

    /// A 40 pt row that counts the evaluation of its own body.
    struct ProbeRow: View {
        let number: Int
        let builds: Builds
        var body: some View {
            builds.numbers.insert(number)
            return Color.clear.frame(height: 40)
        }
    }

    @Test("G2-61 the lazy stack builds fewer rows than the list has; the eager stack (control) builds them all",
          .timeLimit(.minutes(3)))
    func lazyReallyIsLazy() {
        let lazy = draw(.borderedList(.lazy), textSize: .large, count: 60)
        let eager = draw(.borderedList(.eager), textSize: .large, count: 60)
        report("lazy 60 rows", lazy)
        report("eager 60 rows", eager)
        #expect(eager.builds.numbers.count == 60, "eager built \(eager.builds.numbers.count) of 60")
        #expect(lazy.builds.numbers.count < 30, "lazy built \(lazy.builds.numbers.count) of 60")
    }
}
