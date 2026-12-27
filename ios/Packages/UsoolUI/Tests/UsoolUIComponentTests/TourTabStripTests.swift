import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// The tour's tab strip on the narrowest phone at the large accessibility sizes: no tab label is cut off. The strip
/// holds five slots, 75 pt each on 375 pt; an item without the ring has the whole slot, as `UsoolTabBar`'s items do,
/// and the lit item's side insets shrink to the room that is left.
@MainActor
@Suite("TourTabStrip")
struct TourTabStripTests {
    static let stripWidth: CGFloat = 375
    static var slot: CGFloat { stripWidth / CGFloat(UsoolTab.allCases.count) }
    /// The room an item gave its face before this fix: the slot less the ring's 6 pt insets on each side.
    static var oldRoom: CGFloat { slot - 2 * TourTabItem.ringInsets.leading }

    private func naturalWidth(_ tab: UsoolTab, lit: Bool, _ size: SnapshotTextSize) -> CGFloat {
        fittedSize(of: UsoolTabFace(tab: tab, isActive: lit), width: 4000, textSize: size).width
    }

    private func colour(lit: Bool) -> PixelProbe.RGB {
        .init(lit ? UsoolTabBar.activeColor : UsoolTabBar.inactiveColor)
    }

    /// Pixels drawn in the face's own colour (icon and label), the same measure for any rendering of the face.
    private func faceInk(_ view: some View, lit: Bool, _ size: SnapshotTextSize) throws -> Int {
        try #require(PixelProbe(view, textSize: size)).points(near: colour(lit: lit), tolerance: 30).count
    }

    private func item(_ tab: UsoolTab, lit: Bool) -> some View {
        TourTabItem(tab: tab, isHighlighted: lit, onSelect: nil).frame(width: Self.slot)
    }

    /// The label is drawn whole: the ink of the item in its slot is the ink of the face at its natural width.
    @Test(arguments: [SnapshotTextSize.ax3, .ax5])
    func everyItemDrawsItsWholeLabelInItsSlotOn375(size: SnapshotTextSize) throws {
        for tab in UsoolTab.allCases {
            for lit in [false, true] {
                let whole = try faceInk(UsoolTabFace(tab: tab, isActive: lit), lit: lit, size)
                let inSlot = try faceInk(item(tab, lit: lit), lit: lit, size)
                #expect(
                    Double(inSlot) >= Double(whole) * 0.98,
                    "\(tab) lit \(lit) at \(size): \(inSlot) of \(whole) pixels, the label is cut off"
                )
            }
        }
    }

    /// A precondition of the ink test above, not a measure of the item: every face, measured alone at its natural
    /// width, fits a 75 pt slot (the whole slot for an item without the ring; for the lit one, the tint's width that
    /// `TourTabItem.tintWidth` computes for the same room). The face inside the item is what the ink test draws.
    @Test(arguments: [SnapshotTextSize.ax3, .ax5])
    func preconditionEveryFaceFitsA75PointSlot(size: SnapshotTextSize) {
        for tab in UsoolTab.allCases {
            let plain = naturalWidth(tab, lit: false, size)
            #expect(plain <= Self.slot + 0.5, "\(tab) at \(size) needs \(plain) of \(Self.slot)")
            let lit = naturalWidth(tab, lit: true, size)
            let tint = TourTabItem.tintWidth(room: Self.slot, faceWidth: lit)
            #expect(lit <= tint + 0.5, "\(tab) lit at \(size) needs \(lit) of the tint's \(tint)")
        }
    }

    /// Controls: the test sees a cut-off label. At the old 63 pt the same faces are cut off at AX3 and AX5 (some
    /// tab needs more than 63 pt), and the pixel measure falls below the whole label's ink.
    @Test(arguments: [SnapshotTextSize.ax3, .ax5])
    func theControlSeesTheOldRoomOf63PointCutALabelOff(size: SnapshotTextSize) throws {
        #expect(Self.oldRoom == 63)
        let widest = UsoolTab.allCases.map { naturalWidth($0, lit: false, size) }.max() ?? 0
        #expect(widest > Self.oldRoom, "no label needs more than 63 pt at \(size): the control proves nothing")
        var cutOff = 0
        for tab in UsoolTab.allCases {
            let whole = try faceInk(UsoolTabFace(tab: tab, isActive: false), lit: false, size)
            let squeezed = try faceInk(
                UsoolTabFace(tab: tab, isActive: false).frame(width: Self.oldRoom), lit: false, size
            )
            if Double(squeezed) < Double(whole) * 0.98 { cutOff += 1 }
        }
        #expect(cutOff > 0, "63 pt cut no label off at \(size)")
    }

    /// Where the ring fits it keeps its frame minimum, and it never grows past the slot.
    @Test func theTintKeepsItsMinimumWhereItFitsAndNeverPassesTheSlot() {
        let minimum = TourTabItem.ringMinimumSize.width
        #expect(TourTabItem.tintWidth(room: Self.slot, faceWidth: 40) == minimum)
        #expect(TourTabItem.tintWidth(room: Self.slot, faceWidth: 66) <= Self.slot)
        #expect(TourTabItem.tintWidth(room: Self.slot, faceWidth: 74) <= Self.slot)
        // The side inset is 6 pt when there is room for it and shrinks to what is left.
        #expect(TourTabItem.tintWidth(room: 200, faceWidth: 80) == 80 + 2 * TourTabItem.ringInsets.leading)
        let tight = TourTabItem.tintWidth(room: Self.slot, faceWidth: 68)
        #expect(tight < 68 + 2 * TourTabItem.ringInsets.leading && tight >= 68)
    }
}
