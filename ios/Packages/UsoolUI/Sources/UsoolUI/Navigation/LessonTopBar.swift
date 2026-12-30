import SwiftUI
import UsoolDesign

/// The back button, one segment per lesson in the stage, and the position ("3 / 4"). The position and count
/// are parameters, so the bar is right for every lesson (the prototype's "2 / 4" on lesson 3 is a bug, PRD §9
/// deviation 6). Segments are decorative; the position is read as "Lesson 3 of 4".
public struct LessonTopBar: View {
    public static let defaultBackLabel = LocalizedStringResource(
        "Back to the path", bundle: .atURL(Bundle.module.bundleURL)
    )

    private let position: Int
    private let count: Int
    private let backLabel: LocalizedStringResource
    private let onBack: () -> Void

    public init(
        position: Int,
        count: Int,
        backLabel: LocalizedStringResource = LessonTopBar.defaultBackLabel,
        onBack: @escaping () -> Void
    ) {
        self.position = position
        self.count = count
        self.backLabel = backLabel
        self.onBack = onBack
    }

    var filledSegments: Int { min(max(position, 0), max(count, 0)) }

    var positionText: String { "\(position) / \(count)" }

    /// "Lesson 3 of 4": the one catalog key for this sentence, `LessonRow.position` (a row says the same words).
    var spokenPosition: String { LessonRow.spokenPosition(position, of: count, locale: .current) }

    func back() { onBack() }

    private var segments: some View {
        HStack(spacing: UsoolSpace.scale[2]) {
            ForEach(0..<max(count, 0), id: \.self) { index in
                RoundedRectangle(cornerRadius: UsoolRadius.xs, style: .continuous)
                    .fill(index < filledSegments ? UsoolColor.Brand.green : UsoolColor.track)
                    .frame(height: ProgressBar.Thickness.compact.points)
            }
        }
        .accessibilityHidden(true)
    }

    public var body: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            IconButton(systemName: "chevron.left", accessibilityLabel: backLabel, style: .muted, action: back)
            segments
            UsoolText(verbatim: positionText, style: .micro, color: UsoolColor.Text.muted)
                .accessibilityLabel(Text(verbatim: spokenPosition))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

#Preview("Lesson 3 of 4") {
    LessonTopBar(position: 3, count: 4, onBack: {})
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("First of 8 and last of 8") {
    VStack(spacing: 16) {
        LessonTopBar(position: 1, count: 8, onBack: {})
        LessonTopBar(position: 8, count: 8, onBack: {})
    }
    .padding(22)
    .background(UsoolColor.Brand.white)
}

#Preview("AX3") {
    LessonTopBar(position: 3, count: 4, onBack: {})
        .padding(22)
        .background(UsoolColor.Brand.white)
        .dynamicTypeSize(.accessibility3)
}
