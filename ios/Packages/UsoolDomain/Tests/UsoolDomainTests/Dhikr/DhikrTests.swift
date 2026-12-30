import Testing
@testable import UsoolDomain

/// The Home frame's tap handler, copied as it is (`prototype/Home.dc.html`, the Daily remembrance counter):
/// `count: this.state.count >= 10 ? 0 : this.state.count + 1`. Played from 0, `taps` times.
private func prototypeCount(afterTaps taps: Int) -> Int {
    var count = 0
    for _ in 0..<taps {
        count = count >= 10 ? 0 : count + 1
    }
    return count
}

@Suite("Dhikr display count")
struct DhikrTests {
    @Test("PRD §6.3: the target is ten (\"Send blessings on the Prophet ﷺ, ten times\")")
    func target() {
        #expect(Dhikr.target == 10)
    }

    @Test("PRD §6.3: totals 0 to 10 show as they are; 10 shows 10, not 0", arguments: Array(0...10))
    func showsZeroToTen(_ total: Int) {
        #expect(Dhikr.display(total: total) == total)
    }

    @Test("PRD §6.3 and QA §4.4: the tap after 10 wraps to 0 (a cycle of 11), then counts on", arguments: [
        (11, 0), (12, 1), (20, 9), (21, 10), (22, 0), (33, 0), (110, 0), (111, 1),
    ])
    func wrapsAfterTen(_ total: Int, _ shown: Int) {
        #expect(Dhikr.display(total: total) == shown)
    }

    @Test("Every total up to 1,000 shows what the prototype's counter shows after that many taps")
    func matchesPrototypeTapRule() {
        for total in 0...1_000 {
            let shown = Dhikr.display(total: total)
            #expect(shown == prototypeCount(afterTaps: total), "total \(total)")
            #expect((0...Dhikr.target).contains(shown))
        }
    }

    @Test("A negative total cannot happen; it shows 0", arguments: [-1, -10, -11, -12, Int.min])
    func negativeClampsToZero(_ total: Int) {
        #expect(Dhikr.display(total: total) == 0)
    }

    @Test("The largest total stays in range without overflow")
    func largestTotal() {
        #expect((0...Dhikr.target).contains(Dhikr.display(total: Int.max)))
        #expect(Dhikr.display(total: Int.max) == Int.max % 11)
    }
}
