import Testing
@testable import UsoolFeatures

/// G1-45: inline markup in running text. These strings are markup syntax only, not lesson content.
@Suite("G1-45 inline markup")
struct LessonProseTests {
    @Test("G1-45 bold and italic are read, and the markers are not shown")
    func boldAndItalic() {
        let runs = LessonProse.runs("a **b** c *d* e")
        #expect(runs.map(\.text) == ["a ", "b", " c ", "d", " e"])
        #expect(runs.map(\.isBold) == [false, true, false, false, false])
        #expect(runs.map(\.isItalic) == [false, false, false, true, false])
    }

    @Test("G1-45 a marker with no partner stays as typed")
    func loneMarkers() {
        #expect(LessonProse.runs("2 * 3").map(\.text).joined() == "2 * 3")
        #expect(LessonProse.runs("and **open").map(\.text).joined() == "and **open")
        #expect(LessonProse.runs("plain").map(\.text) == ["plain"])
        #expect(LessonProse.runs("").isEmpty)
    }

    @Test("G1-45 text without markers is never changed, Arabic included")
    func unchanged() {
        let source = "\u{0628}\u{0627}\u{0628} and e\u{0301}"
        #expect(Array(LessonProse.runs(source).map(\.text).joined().utf8) == Array(source.utf8))
    }
}
