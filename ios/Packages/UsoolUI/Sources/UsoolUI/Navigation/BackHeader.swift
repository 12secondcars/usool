import SwiftUI
import UsoolDesign

/// The top of a screen pushed from a tab (Qiblah compass, Schools compared, the 99 Names): a white back button, then
/// a small gold kicker ("Prayer") over a short title ("Qiblah compass"), either of which may be left out. The
/// screen's own large title comes below it, from the screen.
public struct BackHeader: View {
    static var kickerColor: Color { UsoolColor.Gold.s700 }

    private let backLabel: LocalizedStringResource
    private let kicker: String?
    private let title: String?
    private let onBack: () -> Void

    /// - Parameters:
    ///   - backLabel: what VoiceOver says for the back button, for example "Back to prayer times".
    ///   - kicker: the small gold line, drawn in capitals, for example "Prayer".
    ///   - title: the short title under it, read as a header.
    public init(
        backLabel: LocalizedStringResource, kicker: String? = nil, title: String? = nil,
        onBack: @escaping () -> Void
    ) {
        self.backLabel = backLabel
        self.kicker = kicker
        self.title = title
        self.onBack = onBack
    }

    func back() { onBack() }

    public var body: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            IconButton(systemName: "chevron.left", accessibilityLabel: backLabel, style: .back, action: back)
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                if let kicker {
                    UsoolText(verbatim: kicker, style: .kicker, color: Self.kickerColor)
                        .accessibilityLabel(Text(verbatim: kicker))
                }
                if let title {
                    UsoolText(verbatim: title, style: .bodyL, weight: .extrabold)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Kicker and title") {
    BackHeader(backLabel: "Back to prayer times", kicker: "Prayer", title: "Qiblah compass", onBack: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Kicker only") {
    BackHeader(backLabel: "Back to Words", kicker: "Stage 2 · Belief", onBack: {})
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX5") {
    ScrollView {
        BackHeader(backLabel: "Back to prayer times", kicker: "Prayer", title: "Qiblah compass", onBack: {})
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
