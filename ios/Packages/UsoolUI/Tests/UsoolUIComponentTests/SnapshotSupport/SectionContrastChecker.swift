import SwiftUI
import Testing
import UsoolDesign

/// A colour named by its token, as `AuditSectionContrastTests` reports it.
struct ContrastToken {
    let name: String
    let rgb: PixelProbe.RGB

    init(name: String, color: Color) { self.init(name: name, rgb: PixelProbe.RGB(color)) }
    init(name: String, rgb: PixelProbe.RGB) { (self.name, self.rgb) = (name, rgb) }

    static let primary = ContrastToken(name: "Text.primary", color: UsoolColor.Text.primary)
    static let body = ContrastToken(name: "Text.body", color: UsoolColor.Text.body)
    static let secondary = ContrastToken(name: "Text.secondary", color: UsoolColor.Text.secondary)
    static let muted = ContrastToken(name: "Text.muted", color: UsoolColor.Text.muted)
    static let gold = ContrastToken(name: "Gold.s700", color: UsoolColor.Gold.s700)
    static let green = ContrastToken(name: "Green.s700", color: UsoolColor.Green.s700)
    static let white = ContrastToken(name: "Brand.white", color: UsoolColor.Brand.white)
    static let card = ContrastToken(name: "Surface.card", color: UsoolColor.Surface.card)
    static let canvas = ContrastToken(name: "Surface.canvas", color: UsoolColor.Surface.canvas)
    static let greenTint = ContrastToken(name: "Surface.greenTint", color: UsoolColor.Surface.greenTint)
    static let brandGold = ContrastToken(name: "Brand.gold", color: UsoolColor.Brand.gold)
}

/// What one group of texts (or one mark) is held to: the runs it holds, their colour, the surface behind them and the
/// ratio they need. WCAG 1.4.3 asks 4.5 for text (3 for large text, not used here), and 1.4.11 asks 3 for a mark.
struct ContrastItem {
    let section: String
    let kind: String
    let runs: [String]
    let token: ContrastToken
    let surface: ContrastToken
    var alsoOn: [ContrastToken] = []
    let threshold: Double
    /// False for a mark that is a recorded finding: it is reported, and not held to `threshold`.
    var holds = true

    static let normalText = 4.5
    static let nonText = 3.0

    static func text(
        _ section: String, _ runs: [String], _ token: ContrastToken, on surface: ContrastToken
    ) -> ContrastItem {
        ContrastItem(
            section: section, kind: "text", runs: runs, token: token, surface: surface, threshold: normalText
        )
    }

    static func mark(
        _ section: String, _ name: String, _ token: ContrastToken, on surface: ContrastToken,
        alsoOn: [ContrastToken] = [], holds: Bool = true
    ) -> ContrastItem {
        ContrastItem(
            section: section, kind: "mark", runs: [name], token: token, surface: surface, alsoOn: alsoOn,
            threshold: nonText, holds: holds
        )
    }
}

/// Measures groups of texts and marks in one rendered section and records every row of the report as an attachment.
@MainActor
final class SectionContrastChecker {
    struct Outcome {
        let tokens: Double
        let worst: Double
    }

    let measure: SectionContrastMeasure
    /// The texts measured so far: a test compares it with the texts the section shows.
    private(set) var texts = 0

    init(measure: SectionContrastMeasure) { self.measure = measure }

    /// At AX5 a run of text has well over a hundred stroke-interior pixels (a single digit has several hundred).
    private static let strokePixelsPerRun = 100

    @discardableResult
    func check(_ item: ContrastItem, in region: CGRect, excluding: CGRect? = nil) -> Outcome {
        let surfaces = [item.surface] + item.alsoOn
        let result = measure.measure(
            region: region, excluding: excluding, foreground: item.token.rgb, surfaces: surfaces.map(\.rgb)
        )
        let tokens = surfaces.map { item.token.rgb.contrast(with: $0.rgb) }.min() ?? 0
        let worst = result.worst
        let name = "\(item.section) | \(item.runs.joined(separator: " / "))"
        let passes = tokens >= item.threshold && worst >= item.threshold && result.cores > 0
        let status = passes ? "PASS" : (item.holds ? "FAIL" : "FINDING")
        let backgrounds = surfaces.map(\.name).joined(separator: "+")
        let row = String(
            format: "ROW | %@ | %@ | %@ | %@ | %@ | %.2f | %.2f | %.1f | %@", item.section, item.kind,
            item.runs.joined(separator: " / "), item.token.name, backgrounds, tokens, worst, item.threshold, status
        )
        Attachment.record(row, named: "H-42 j contrast: \(name)")
        #expect(!item.holds || tokens >= item.threshold, "\(name): tokens \(tokens) under \(item.threshold)")
        #expect(
            result.cores >= Self.strokePixelsPerRun * item.runs.count,
            "\(name): \(result.cores) stroke pixels of \(item.token.name) in \(region), \(item.runs.count) runs"
        )
        #expect(result.judged > 0, "\(name): no surface beside any pixel of \(item.token.name)")
        #expect(!item.holds || worst >= item.threshold, "\(name): worst rendered \(worst) under \(item.threshold)")
        #expect(
            result.unexpected.isEmpty, "\(name): unexpected surfaces beside \(item.token.name): \(result.unexpected)"
        )
        #expect(
            result.bands >= item.runs.count,
            "\(name): \(result.bands) separate lines of \(item.token.name), \(item.runs.count) runs"
        )
        if item.kind == "text" { texts += item.runs.count }
        return Outcome(tokens: tokens, worst: worst)
    }
}
