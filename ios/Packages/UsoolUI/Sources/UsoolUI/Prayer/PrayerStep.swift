import SwiftUI
import UsoolDesign

/// The body position a prayer step is done in. The content pack names it ("standing", "bowing", "prostration",
/// "sitting"); the figure beside the step is decoration, because the step label already says the posture in words.
public enum PrayerPosture: CaseIterable, Sendable {
    case standing, bowing, prostration, sitting

    public init?(contentValue: String) {
        switch contentValue {
        case "standing": self = .standing
        case "bowing": self = .bowing
        case "prostration": self = .prostration
        case "sitting": self = .sitting
        default: return nil
        }
    }
}

/// A line drawing of one posture in a 24 by 24 grid, scaled to fit. Same strokes as the prototype's icons.
struct PostureFigure: Shape {
    let posture: PrayerPosture

    func path(in rect: CGRect) -> Path {
        let unit = min(rect.width, rect.height) / 24
        let origin = CGPoint(x: rect.midX - 12 * unit, y: rect.midY - 12 * unit)
        func point(_ col: CGFloat, _ row: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + col * unit, y: origin.y + row * unit)
        }
        var path = Path()
        func head(_ col: CGFloat, _ row: CGFloat) {
            let corner = point(col - 2, row - 2)
            path.addEllipse(in: CGRect(x: corner.x, y: corner.y, width: 4 * unit, height: 4 * unit))
        }
        func line(_ points: [(CGFloat, CGFloat)]) {
            guard let first = points.first else { return }
            path.move(to: point(first.0, first.1))
            for next in points.dropFirst() { path.addLine(to: point(next.0, next.1)) }
        }
        switch posture {
        case .standing:
            head(12, 4)
            line([(12, 6.5), (12, 15)])
            line([(12, 15), (10, 22)])
            line([(12, 15), (14, 22)])
            line([(9, 10.5), (15, 10.5)])
        case .bowing:
            head(19.5, 9)
            line([(17, 10), (7, 10)])
            line([(7, 10), (6.5, 22)])
            line([(7, 10), (8, 22)])
            line([(14, 10), (12.5, 15.5)])
        case .prostration:
            head(19, 18.5)
            line([(17, 17.5), (8, 12.5)])
            line([(8, 12.5), (11.5, 20.5)])
            line([(11.5, 20.5), (4, 20.5)])
            line([(13, 15.3), (15, 20.5)])
            line([(2, 22.5), (22, 22.5)])
        case .sitting:
            head(10, 5)
            line([(10, 7.5), (10, 16.5)])
            line([(10, 16.5), (18, 16.5), (17, 22)])
            line([(10, 16.5), (8, 21.5), (17, 21.5)])
            line([(10, 11), (15, 14.5)])
        }
        return path
    }
}

/// One step of the prayer walkthrough: a posture figure, a label like "Step 4 of 12 · Bowing" (finished text from the
/// content pack, never built here), the step title, the instruction, the phrases to say and an optional school note.
/// Every phrase sits on the same canvas panel `PhraseBlock` uses, one per phrase, with the user's "Show Arabic"
/// setting respected. Large-steps mode is a separate screen (G3-10).
public struct PrayerStep: View {
    /// One thing to say in this step.
    public struct Phrase: Hashable, Sendable {
        public let arabic: String
        public let transliteration: String
        public let english: String

        public init(arabic: String, transliteration: String, english: String) {
            self.arabic = arabic
            self.transliteration = transliteration
            self.english = english
        }
    }

    /// The figure repeats what the label says, so VoiceOver skips it.
    static let iconIsDecorative = true

    let label: String
    private let posture: PrayerPosture
    private let title: String
    private let text: String
    let phrases: [Phrase]
    private let note: String?
    private let showArabic: Bool
    private let arabicStyle: UsoolFont.ArabicStyle
    @State private var isRevealed = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var tile: CGFloat = 60
    @ScaledMetric(relativeTo: .body) private var figure: CGFloat = 44

    public init(
        label: String,
        posture: PrayerPosture,
        title: String,
        text: String,
        phrases: [Phrase] = [],
        note: String? = nil,
        showArabic: Bool = true,
        arabicStyle: UsoolFont.ArabicStyle = .s
    ) {
        self.label = label
        self.posture = posture
        self.title = title
        self.text = text
        self.phrases = phrases
        self.note = note
        self.showArabic = showArabic
        self.arabicStyle = arabicStyle
    }

    private var isArabicVisible: Bool { showArabic || isRevealed }

    private var icon: some View {
        PostureFigure(posture: posture)
            .stroke(
                UsoolColor.Brand.green,
                style: StrokeStyle(lineWidth: 1.6 * figure / 24, lineCap: .round, lineJoin: .round)
            )
            .frame(width: figure, height: figure)
            .frame(width: tile, height: tile)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.greenTint)
            )
            .accessibilityHidden(Self.iconIsDecorative)
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: label, style: .micro, color: UsoolColor.Text.muted)
            UsoolText(verbatim: title, style: .titleS, lineHeight: .declared)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    public var body: some View {
        Card {
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: UsoolSpace.scale[6]))
                : AnyLayout(HStackLayout(alignment: .center, spacing: UsoolSpace.scale[7]))
            layout {
                icon
                heading
            }
            RichText(text, style: .bodyS)
            ForEach(Array(phrases.enumerated()), id: \.offset) { _, phrase in
                ArabicPanel(
                    parts: ArabicPanel.parts(hasTransliteration: true, isArabicVisible: isArabicVisible),
                    arabic: phrase.arabic, transliteration: phrase.transliteration, english: phrase.english,
                    arabicStyle: arabicStyle, onReveal: { isRevealed = true }
                )
            }
            if let note {
                Callout(note)
            }
        }
    }
}

#if DEBUG
extension PreviewSamples {
    static let takbirPhrase = PrayerStep.Phrase(
        arabic: prayerStep1Arabic, transliteration: prayerStep1Transliteration, english: prayerStep1English
    )
    static let sujudPhrase = PrayerStep.Phrase(
        arabic: prayerStep6Arabic, transliteration: prayerStep6Transliteration, english: prayerStep6English
    )
}

#Preview("Standing, one phrase") {
    PrayerStep(
        label: PreviewSamples.prayerStep1Label, posture: .standing, title: PreviewSamples.prayerStep1Title,
        text: PreviewSamples.prayerStep1Body,
        phrases: [PreviewSamples.takbirPhrase]
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Bowing") {
    PrayerStep(
        label: PreviewSamples.prayerStep4Label, posture: .bowing, title: PreviewSamples.prayerStep4Title,
        text: "Instruction text."
    )
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Prostration, with a note") {
    PrayerStep(
        label: PreviewSamples.prayerStep6Label, posture: .prostration, title: PreviewSamples.prayerStep6Title,
        text: PreviewSamples.prayerStep6Body,
        phrases: [PreviewSamples.sujudPhrase],
        note: PreviewSamples.prayerStep6Note
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Sitting, Arabic hidden") {
    PrayerStep(
        label: PreviewSamples.prayerStep7Label, posture: .sitting, title: PreviewSamples.prayerStep7Title,
        text: "Instruction text.",
        phrases: [PreviewSamples.takbirPhrase],
        showArabic: false
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Two phrases, AX5") {
    ScrollView {
        PrayerStep(
            label: PreviewSamples.prayerStep5Label, posture: .standing, title: PreviewSamples.prayerStep5Title,
            text: PreviewSamples.prayerStep5Body,
            phrases: PreviewSamples.prayerStep5Phrases,
            note: PreviewSamples.prayerStep2Note
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
