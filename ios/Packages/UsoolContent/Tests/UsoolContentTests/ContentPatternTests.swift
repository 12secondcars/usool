import Testing
@testable import UsoolContent

private func zeros(_ count: Int) -> String { String(repeating: "0", count: count) }

/// The string patterns from `content-schema.json`, checked without `Regex` so they cost nothing at launch.
struct ContentPatternTests {
    @Test(
        "Each pattern accepts what the schema's regular expression accepts",
        arguments: [
            (ContentPattern.lessonId, ["1.1", "3.13", "7.99"]),
            (.stageId, ["1", "7"]),
            (.slug, ["a", "a-lesson", "lesson-2-b"]),
            (.wordId, ["iman", "al-wudu", "a-", "-"]),
            (.sha256, [String(repeating: "0", count: 64), String(repeating: "af", count: 32)]),
            (.contentHash, ["sha256:" + String(repeating: "9", count: 64)]),
        ]
    )
    func accepts(_ pattern: ContentPattern, _ values: [String]) {
        for value in values {
            #expect(pattern.matches(value), "\(pattern.rawValue) should match \(value)")
        }
    }

    @Test(
        "Each pattern rejects what the schema's regular expression rejects",
        arguments: [
            (ContentPattern.lessonId, ["", "1", "0.1", "8.1", "1.", "1.100", "1.a", "1.1 ", "11.1", "1.1\n"]),
            (.stageId, ["", "0", "8", "12", "a", "1 "]),
            (.slug, ["", "-a", "a-", "a--b", "A", "a b", "a_b"]),
            (.wordId, ["", "A", "a b", "a_b", "é"]),
            (.sha256, ["", zeros(63), String(repeating: "A", count: 64), String(repeating: "g", count: 64)]),
            (.contentHash, ["", "md5:x", zeros(64), "sha256:" + zeros(63)]),
        ]
    )
    func rejects(_ pattern: ContentPattern, _ values: [String]) {
        for value in values {
            #expect(!pattern.matches(value), "\(pattern.rawValue) should not match \(value.debugDescription)")
        }
    }
}
