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
    nonisolated static var ringMinimumSize: CGSize { CGSize(width: UsoolSpace.scale[16], height: UsoolSpace.scale[15]) }
    /// Space between the face and the ring's edge (frame: padding 4 above and below, 6 at the sides).
    nonisolated static var ringInsets: EdgeInsets {
        EdgeInsets(
            top: UsoolSpace.scale[2], leading: UsoolSpace.scale[3], bottom: UsoolSpace.scale[2],
            trailing: UsoolSpace.scale[3]
        )
    }

    let tab: UsoolTab
    let isHighlighted: Bool
    let onSelect: ((UsoolTab) -> Void)?

    /// The gold ring's width. The frame draws it as a box-shadow, so it sits outside the tinted item.
    nonisolated static var ringWidth: CGFloat { UsoolSpace.scale[1] }

    /// How wide the highlight is, given the room its slot offers and the width its face needs. The ring (2 pt, drawn
    /// outside the tint) keeps clear of the neighbouring slots while the face fits without it; a face that needs
    /// more takes up to the whole slot. The side insets shrink to the room that is left (never below zero) and the
    /// tint is at least `ringMinimumSize.width` where that fits.
    nonisolated static func tintWidth(room: CGFloat, faceWidth: CGFloat) -> CGFloat {
        let available = min(room, max(room - 2 * ringWidth, faceWidth))
        let side = min(ringInsets.leading, max(0, (available - faceWidth) / 2))
        return min(max(ringMinimumSize.width, faceWidth + 2 * side), available)
    }

    /// The face every item draws, lit or not.
    private var face: some View {
        UsoolTabFace(tab: tab, isActive: isHighlighted)
    }

    /// The lit item: the face with the ring around it, as wide as `tintWidth(room:faceWidth:)` allows.
    private var ring: some View {
        let shape = RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
        let outer = RoundedRectangle(cornerRadius: UsoolRadius.m + Self.ringWidth, style: .continuous)
        return TourRingLayout { face }
            .background(shape.fill(UsoolColor.Surface.greenTint))
            .overlay { outer.strokeBorder(UsoolColor.Brand.gold, lineWidth: Self.ringWidth).padding(-Self.ringWidth) }
    }

    /// An item without the ring has the whole slot, as `UsoolTabBar`'s items have; the lit one is centred in it.
    private var slot: some View {
        Group {
            if isHighlighted {
                ring
            } else {
                face
                    .padding(.vertical, Self.ringInsets.top)
                    .frame(minHeight: Self.ringMinimumSize.height)
            }
        }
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

/// Lays the lit item's face out in its ring: the width comes from `TourTabItem.tintWidth(room:faceWidth:)` for the
/// room the slot offers, the height is the face and its vertical insets (at least the ring's minimum).
private struct TourRingLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let face = subviews[0].sizeThatFits(.unspecified)
        let insets = TourTabItem.ringInsets
        return CGSize(
            width: TourTabItem.tintWidth(room: proposal.width ?? .infinity, faceWidth: face.width),
            height: max(TourTabItem.ringMinimumSize.height, face.height + insets.top + insets.bottom)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified)
    }
}
