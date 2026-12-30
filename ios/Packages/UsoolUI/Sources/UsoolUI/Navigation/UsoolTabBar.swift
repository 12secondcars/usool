import SwiftUI
import UsoolDesign

/// The five tabs of PRD §4.1, in order.
public enum UsoolTab: String, CaseIterable, Identifiable, Sendable {
    case today, path, prayer, words, heart

    public var id: String { rawValue }

    /// 1-based position, read to VoiceOver as "Tab, n of 5".
    var position: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }

    var positionText: String {
        String(localized: "Tab, \(position) of \(Self.allCases.count)", bundle: .module)
    }

    var title: String {
        switch self {
        case .today: String(localized: "Today", bundle: .module)
        case .path: String(localized: "Path", bundle: .module)
        case .prayer: String(localized: "Prayer", bundle: .module)
        case .words: String(localized: "Words", bundle: .module)
        case .heart: String(localized: "Heart", bundle: .module)
        }
    }

    /// SF Symbols closest to the prototype's line icons (house, winding path, clock, open book, heart).
    var symbol: String {
        switch self {
        case .today: "house"
        case .path: "point.topleft.down.curvedto.point.bottomright.up"
        case .prayer: "clock"
        case .words: "book"
        case .heart: "heart"
        }
    }
}

/// The custom bottom bar (78 pt plus the safe area), drawn to match the prototype rather than the iOS 26 floating
/// bar. Icons and labels are always shown; the active tab is green 700, the others muted.
public struct UsoolTabBar: View {
    static let height: CGFloat = 78
    static let bottomPadding: CGFloat = 14
    static let minimumTabSize = CGSize(width: 64, height: 48)
    /// The icon's side and the gap between icon and label, shared by every tab face (here and in the tour's strip).
    static let iconSize: CGFloat = 22
    static var iconLabelSpacing: CGFloat { UsoolSpace.scale[1] + 1 }
    static let activeColor = UsoolColor.Green.s700
    static let inactiveColor = UsoolColor.Text.muted

    private let selection: UsoolTab
    private let onSelect: (UsoolTab) -> Void

    public init(selection: UsoolTab, onSelect: @escaping (UsoolTab) -> Void) {
        self.selection = selection
        self.onSelect = onSelect
    }

    func select(_ tab: UsoolTab) { onSelect(tab) }

    func isSelected(_ tab: UsoolTab) -> Bool { tab == selection }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(UsoolTab.allCases) { tab in
                TabBarItem(tab: tab, isSelected: isSelected(tab), onSelect: { select(tab) })
            }
        }
        .padding(.bottom, Self.bottomPadding)
        .frame(maxWidth: .infinity)
        .frame(height: Self.height)
        // Labels scale with Dynamic Type and shrink to fit their slot; the large content viewer carries the rest.
        .background(alignment: .top) {
            UsoolColor.Surface.card
                .overlay(alignment: .top) { UsoolColor.Border.default.frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityElement(children: .contain)
    }
}

/// The face every tab shares: the icon above the label, in green 700 when active and muted otherwise, the active
/// label bold. No size, no shape: the bar and the tour's strip each add their own around it. The label scales with
/// Dynamic Type up to AX1 (03 §8); the large content viewer carries the rest (`usoolTabLargeContentViewer`).
struct UsoolTabFace: View {
    let tab: UsoolTab
    let isActive: Bool

    private var color: Color { isActive ? UsoolTabBar.activeColor : UsoolTabBar.inactiveColor }

    var body: some View {
        VStack(spacing: UsoolTabBar.iconLabelSpacing) {
            Image(systemName: tab.symbol)
                .resizable()
                .scaledToFit()
                .frame(width: UsoolTabBar.iconSize, height: UsoolTabBar.iconSize)
                .foregroundStyle(color)
            UsoolText(
                verbatim: tab.title, style: .micro, weight: isActive ? .bold : .semibold, color: color,
                alignment: .center
            )
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)  // 03 §8: labels cap at AX1
        }
    }
}

extension View {
    /// What the large content viewer shows for a tab when its label is held at AX1.
    func usoolTabLargeContentViewer(_ tab: UsoolTab) -> some View {
        accessibilityShowsLargeContentViewer {
            Label(tab.title, systemImage: tab.symbol)
        }
    }
}

private struct TabBarItem: View {
    let tab: UsoolTab
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            UsoolTabFace(tab: tab, isActive: isSelected)
                .frame(
                    minWidth: UsoolTabBar.minimumTabSize.width, maxWidth: .infinity,
                    minHeight: UsoolTabBar.minimumTabSize.height
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressOpacityButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tab.title)
        .accessibilityValue(tab.positionText)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .usoolTabLargeContentViewer(tab)
    }
}

#Preview("Today") {
    VStack {
        Spacer()
        UsoolTabBar(selection: .today, onSelect: { _ in })
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Each tab") {
    VStack(spacing: 12) {
        ForEach(UsoolTab.allCases) { tab in
            UsoolTabBar(selection: tab, onSelect: { _ in })
        }
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Prayer, AX3") {
    UsoolTabBar(selection: .prayer, onSelect: { _ in })
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}
