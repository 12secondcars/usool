import SwiftUI

extension TourOverlay {
    /// For a screen: the overlay takes the height it is given, the room going between the stop's tips and the
    /// buttons, so the buttons sit just above the tab strip as `TourBody` draws them. Left unset, the overlay keeps its
    /// own height, for a screen that scrolls it at accessibility sizes and for the component snapshots.
    public func fillingHeight(_ fills: Bool = true) -> Self {
        var copy = self
        copy.fillsHeight = fills
        return copy
    }
}
