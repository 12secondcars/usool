import SwiftUI
import UsoolDesign

/// How a marked sentence on the Opening is set: the dedication in its own style, or a label in a table style.
enum OpeningFace {
    /// The dedication: `UsoolFont.OpeningDedication`, the frame's 31.5 pt line pitch and no letter tightening
    /// (`Splash.dc.html:36`, ADR 025 addendum).
    case dedication
    /// A label that declares no line height (the "new here" link): the font's own line.
    case label(UsoolFont.Style, base: UsoolFonts.SansWeight, accent: UsoolFonts.SansWeight)

    func font(isAccent: Bool) -> Font {
        switch self {
        case .dedication: UsoolFont.OpeningDedication.font(accent: isAccent)
        case let .label(style, base, accent): UsoolFont.font(style, weight: isAccent ? accent : base)
        }
    }
}

/// A sentence that carries one `**bold**` phrase, drawn in gold. VoiceOver reads the sentence without the markers.
struct OpeningMarkedText: View {
    let source: String
    let face: OpeningFace
    let color: Color
    let alignment: TextAlignment

    init(_ source: String, face: OpeningFace, color: Color, alignment: TextAlignment) {
        self.source = source
        self.face = face
        self.color = color
        self.alignment = alignment
    }

    var attributed: AttributedString {
        var result = AttributedString()
        for run in InlineMarkup.runs(source) {
            var part = AttributedString(run.text)
            part.font = face.font(isAccent: run.isBold)
            part.foregroundColor = run.isBold ? SplashMetrics.gold : color
            result += part
        }
        return result
    }

    var body: some View {
        text
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text(verbatim: InlineMarkup.plain(source)))
    }

    /// The dedication carries its own line pitch and no letter tightening, only the ligature-free hairline
    /// (`UsoolFont.OpeningDedication`); the link declares no line height and tracks like `UsoolText` (`usoolTracking`).
    @ViewBuilder private var text: some View {
        switch face {
        case .dedication:
            Text(attributed)
                .tracking(UsoolFont.ligatureFreeTracking)
                .usoolOpeningDedicationLineHeight()
        case let .label(style, _, _):
            Text(attributed).usoolTracking(style)
        }
    }
}
