import SwiftUI
import UsoolDesign

/// The five tabs with the current stop's tab highlighted: a green tint, a 2 pt gold ring and a bold label, so the
/// highlight is not colour alone; VoiceOver hears it as the selected tab. A picture when there is no `onSelect`.
/// Each tab is the face `UsoolTabBar` draws (`UsoolTabFace`); the highlight is a ring that hugs the face as the
/// frame's does (`TourBody.dc.html:315`), centred in the fifth of the strip the tab owns.
struct TourTabStrip: View {
    let highlighted: UsoolTab?
    let onSelect: ((UsoolTab) -> Void)?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(UsoolTab.allCases) { tab in
                TourTabItem(tab: tab, isHighlighted: tab == highlighted, onSelect: onSelect)
            }
        }
        .padding(.bottom, UsoolTabBar.bottomPadding)
        .frame(maxWidth: .infinity)
        .frame(minHeight: UsoolTabBar.height)
        .background(alignment: .top) {
            UsoolColor.Surface.card
                .overlay(alignment: .top) { UsoolColor.Border.default.frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityElement(children: .contain)
    }
}

struct TourTabItem: View {
    /// The highlight ring is at least this wide and tall, whatever the label needs (frame: min 64 by 52).
    static var ringMinimumSize: CGSize { CGSize(width: UsoolSpace.scale[16], height: UsoolSpace.scale[15]) }
    /// Space between the face and the ring's edge (frame: padding 4 above and below, 6 at the sides).
    static var ringInsets: EdgeInsets {
        EdgeInsets(
            top: UsoolSpace.scale[2], leading: UsoolSpace.scale[3], bottom: UsoolSpace.scale[2],
            trailing: UsoolSpace.scale[3]
        )
    }

    let tab: UsoolTab
    let isHighlighted: Bool
    let onSelect: ((UsoolTab) -> Void)?

    /// The gold ring's width. The frame draws it as a box-shadow, so it sits outside the tinted item.
    static var ringWidth: CGFloat { UsoolSpace.scale[1] }

    private var ring: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
        let outer = RoundedRectangle(cornerRadius: UsoolRadius.m + Self.ringWidth, style: .continuous)
        return UsoolTabFace(tab: tab, isActive: isHighlighted)
            .padding(Self.ringInsets)
            .frame(minWidth: Self.ringMinimumSize.width, minHeight: Self.ringMinimumSize.height)
            .background(shape.fill(isHighlighted ? UsoolColor.Surface.greenTint : Color.clear))
            .overlay {
                if isHighlighted {
                    outer.strokeBorder(UsoolColor.Brand.gold, lineWidth: Self.ringWidth).padding(-Self.ringWidth)
                }
            }
    }

    /// The tab's slot: the ring centred in the fifth of the strip, the whole slot the target when tappable.
    private var slot: some View {
        ring
            .frame(maxWidth: .infinity, minHeight: UsoolTabBar.minimumTabSize.height)
            .contentShape(Rectangle())
    }

    @ViewBuilder var body: some View {
        if let onSelect {
            Button(action: { onSelect(tab) }, label: { slot })
                .buttonStyle(PressOpacityButtonStyle())
                .accessibilityLabel(tab.title)
                .accessibilityValue(tab.positionText)
                .accessibilityAddTraits(isHighlighted ? .isSelected : [])
                .usoolTabLargeContentViewer(tab)
        } else {
            slot
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(tab.title)
                .accessibilityValue(tab.positionText)
                .accessibilityAddTraits(isHighlighted ? [.isStaticText, .isSelected] : .isStaticText)
                .usoolTabLargeContentViewer(tab)
        }
    }
}
