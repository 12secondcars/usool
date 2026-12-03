import SwiftUI
import UsoolDesign

/// The top of a tab screen: a greeting line (for example the Hijri date), the screen title and trailing icon
/// buttons. Everything shown comes in as a parameter. At accessibility sizes the buttons move under the title.
public struct ScreenHeader<Trailing: View>: View {
    static var titleTraits: AccessibilityTraits { .isHeader }

    private let greeting: String?
    private let title: String
    private let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(greeting: String? = nil, title: String, @ViewBuilder trailing: () -> Trailing) {
        self.greeting = greeting
        self.title = title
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
    public init(greeting: String? = nil, title: String) {
        self.init(greeting: greeting, title: title, trailing: { EmptyView() })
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
