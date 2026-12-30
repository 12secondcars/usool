import Foundation

/// A small reader of Swift source for `PackageImportsTests`: it knows what is a comment and what is a string, so the
/// text of either never reads as code, and it reads statements one at a time (a `;` ends one).
enum SwiftSourceScan {
    /// One statement at a time: attributes (`@_exported`, `@preconcurrency`) and an access modifier before the
    /// `import`, and the scoped form (`import struct Foundation.Date`) reduced to its module.
    private static let importPattern = try? NSRegularExpression(
        pattern: #"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|package|private|fileprivate|open)\s+)?"#
            + #"import\s+(?:(?:struct|class|enum|protocol|typealias|func|var|let)\s+)?([A-Za-z_]\w*)"#
    )

    /// The source with its comments removed (newlines kept) and, when `keepStrings` is false, the contents of string
    /// literals blanked. It follows the language's own rules: `//` inside a string is not a comment, and `"""` opens
    /// a multi-line string.
    static func code(of source: String, keepStrings: Bool = true) -> String {
        var scanner = SourceScanner(chars: Array(source), keepStrings: keepStrings)
        return scanner.run()
    }

    /// The module of every `import` statement, comments and string contents excluded.
    static func importedModules(in source: String) -> [String] {
        guard let pattern = importPattern else { return [] }
        let statements = code(of: source, keepStrings: false)
            .split(whereSeparator: { $0 == "\n" || $0 == ";" }).map(String.init)
        return statements.compactMap { statement in
            let range = NSRange(statement.startIndex..., in: statement)
            guard let match = pattern.firstMatch(in: statement, range: range) else { return nil }
            return Range(match.range(at: 1), in: statement).map { String(statement[$0]) }
        }
    }

    /// Which of `names` appear in the code, as a name and not as the end of a longer one (`footprint(` is not
    /// `print(`).
    static func namesUsed(_ names: [String], in source: String) -> [String] {
        let text = code(of: source)
        return names.filter { name in
            let startsWithLetter = name.first?.isLetter ?? false
            var searchStart = text.startIndex
            while let found = text.range(of: name, range: searchStart..<text.endIndex) {
                let before = found.lowerBound > text.startIndex ? text[text.index(before: found.lowerBound)] : " "
                let continuesAName = before.isLetter || before.isNumber || before == "_"
                if !(startsWithLetter && continuesAName) { return true }
                searchStart = found.upperBound
            }
            return false
        }
    }
}

private struct SourceScanner {
    enum Mode { case code, lineComment, blockComment, string, multilineString }

    let chars: [Character]
    let keepStrings: Bool
    var output = ""
    var index = 0
    var mode = Mode.code

    init(chars: [Character], keepStrings: Bool) {
        self.chars = chars
        self.keepStrings = keepStrings
    }

    mutating func run() -> String {
        while index < chars.count { step() }
        return output
    }

    private func char(_ offset: Int) -> Character? { index + offset < chars.count ? chars[index + offset] : nil }

    private var atTripleQuote: Bool { char(0) == "\"" && char(1) == "\"" && char(2) == "\"" }

    private mutating func emit(_ character: Character, isStringContent: Bool = false) {
        output.append(isStringContent && !keepStrings && character != "\n" ? " " : character)
    }

    private mutating func step() {
        switch mode {
        case .code: stepCode()
        case .lineComment: stepLineComment()
        case .blockComment: stepBlockComment()
        case .string: stepString()
        case .multilineString: stepMultilineString()
        }
    }

    private mutating func stepCode() {
        let current = chars[index]
        if current == "/", char(1) == "/" {
            mode = .lineComment
            index += 2
        } else if current == "/", char(1) == "*" {
            mode = .blockComment
            output.append(" ")
            index += 2
        } else if atTripleQuote {
            mode = .multilineString
            output += "\"\"\""
            index += 3
        } else {
            if current == "\"" { mode = .string }
            output.append(current)
            index += 1
        }
    }

    private mutating func stepLineComment() {
        if chars[index] == "\n" {
            mode = .code
            output.append("\n")
        }
        index += 1
    }

    private mutating func stepBlockComment() {
        if chars[index] == "*", char(1) == "/" {
            mode = .code
            index += 2
            return
        }
        if chars[index] == "\n" { output.append("\n") }
        index += 1
    }

    private mutating func stepString() {
        let current = chars[index]
        if current == "\\" {
            emit(current, isStringContent: true)
            if let escaped = char(1) { emit(escaped, isStringContent: true) }
            index += 2
            return
        }
        if current == "\"" {
            mode = .code
            output.append(current)
        } else {
            emit(current, isStringContent: true)
        }
        index += 1
    }

    private mutating func stepMultilineString() {
        if atTripleQuote {
            mode = .code
            output += "\"\"\""
            index += 3
            return
        }
        emit(chars[index], isStringContent: true)
        index += 1
    }
}
