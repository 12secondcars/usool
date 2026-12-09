import Foundation

/// Reads `content/tour.yaml` for the tour tests, so they check the real copy instead of a retyped one.
/// It handles only what that file uses: two top-level lists of two-space-indented mappings, one nested list per
/// item (`starts` of mappings, `tips` of scalars), and plain or single-quoted one-line scalars.
enum TourContentFixture {
    struct Item {
        var fields: [String: String] = [:]
        /// `starts` for profiles (each a mapping), `tips` for stops (each a scalar, under the "text" key).
        var list: [[String: String]] = []

        subscript(_ key: String) -> String? { fields[key] }
    }

    struct Content {
        var profiles: [Item] = []
        var stops: [Item] = []
    }

    static func load() throws -> Content {
        var tour = Content()
        var section = ""
        var items: [Item] = []
        func flush() {
            if section == "profiles" { tour.profiles = items }
            if section == "stops" { tour.stops = items }
        }
        let text = try PathStagesFixture.contentText("content/tour.yaml")
        for raw in text.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = String(raw)
            if line.hasPrefix("#") { continue }
            if !line.hasPrefix(" "), !line.hasPrefix("-"), line.hasSuffix(":") {
                flush()
                section = String(line.dropLast())
                items = []
            } else if line.hasPrefix("- ") {
                var item = Item()
                let (key, value) = pair(String(line.dropFirst(2)))
                item.fields[key] = value
                items.append(item)
            } else if line.hasPrefix("    "), !items.isEmpty, !items[items.count - 1].list.isEmpty {
                let (key, value) = pair(String(line.dropFirst(4)))
                let last = items[items.count - 1].list.count - 1
                items[items.count - 1].list[last][key] = value
            } else if line.hasPrefix("  - "), !items.isEmpty {
                let entry = String(line.dropFirst(4))
                if items[items.count - 1].fields["tips"] != nil {
                    items[items.count - 1].list.append(["text": scalar(entry)])
                } else {
                    let (key, value) = pair(entry)
                    items[items.count - 1].list.append([key: value])
                }
            } else if line.hasPrefix("  "), !items.isEmpty {
                let (key, value) = pair(String(line.dropFirst(2)))
                items[items.count - 1].fields[key] = value
            }
        }
        flush()
        return tour
    }

    /// "key: value" split at the first ": "; a bare "key:" gives an empty value.
    private static func pair(_ text: String) -> (String, String) {
        if text.hasSuffix(":") { return (String(text.dropLast()), "") }
        guard let range = text.range(of: ": ") else { return (text, "") }
        return (String(text[..<range.lowerBound]), scalar(String(text[range.upperBound...])))
    }

    /// A plain scalar, or a single-quoted one with '' for a quote.
    private static func scalar(_ text: String) -> String {
        guard text.count >= 2, text.hasPrefix("'"), text.hasSuffix("'") else { return text }
        return String(text.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
    }
}
