import SwiftUI
import UsoolDesign

/// The top of a tab screen: a greeting line (for example the Hijri date), the screen title, an optional gold line
/// under it (the Prayer tab's Hijri date) and trailing buttons. Everything shown comes in as a parameter. At
/// accessibility sizes the buttons move under the title.
public struct ScreenHeader<Trailing: View>: View {
    static var titleTraits: AccessibilityTraits { .isHeader }
    /// Small gold text is `Gold.s700` (CLAUDE.md rule 4, contrast).
    static var subtitleColor: Color { UsoolColor.Gold.s700 }

    private let greeting: String?
    private let title: String
    private let subtitle: String?
    private let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(
        greeting: String? = nil, title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing
    ) {
        self.greeting = greeting
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            if let greeting {
                UsoolText(verbatim: greeting, style: .caption, weight: .semibold, color: UsoolColor.Text.muted)
            }
            UsoolText(verbatim: title, style: .titleL)
                .accessibilityAddTraits(Self.titleTraits)
                .accessibilityHeading(.h1)
            if let subtitle {
                UsoolText(verbatim: subtitle, style: .captionS, weight: .semibold, color: Self.subtitleColor)
            }
        }
    }

    private var buttons: some View {
        HStack(spacing: UsoolSpace.scale[4]) { trailing }
    }

    public var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                    titles
                    buttons
                }
            } else {
                HStack(alignment: .bottom, spacing: UsoolSpace.scale[6]) {
                    titles
                    Spacer(minLength: 0)
                    buttons
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    public init(greeting: String? = nil, title: String, subtitle: String? = nil) {
        self.init(greeting: greeting, title: title, subtitle: subtitle, trailing: { EmptyView() })
    }
}

#Preview("Today") {
    ScreenHeader(greeting: "Assalamu alaykum · 19 Jumada al-Thani", title: "Today") {
        IconButton(systemName: "questionmark.circle", accessibilityLabel: "Replay the app tour", action: {})
        IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Prayer") {
    ScreenHeader(greeting: "Toronto · Sun 29 Nov 2026", title: "Prayer", subtitle: "19 Jumada al-Thani 1448 AH") {
        PillLink("How to pray", action: {})
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Title only") {
    ScreenHeader(title: "Your path")
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScreenHeader(greeting: "Assalamu alaykum · 19 Jumada al-Thani", title: "Today") {
        IconButton(systemName: "person.2", accessibilityLabel: "Your circle", action: {})
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
