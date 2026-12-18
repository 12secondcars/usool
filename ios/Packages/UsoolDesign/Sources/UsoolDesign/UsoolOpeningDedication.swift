import SwiftUI

extension UsoolFont {
    /// The Opening dedication's own text style, from `prototype/Splash.dc.html:36` (a 21 px heading at
    /// `line-height: 1.5`, semibold, with the gold word at 800).
    ///
    /// It is the one exception to the type table's line height (03 §3.2, ADR 025 addendum, 17 Dec 2026, decided by
    /// Josh as H-39 (al)): the Opening is the screen he approved at the founder gate and shows on every launch, so its
    /// line pitch is the frame's 31.5 pt (21 px at 1.5) at the default text size, not `titleM`'s 1.25 line (27.5 pt).
    /// The pitch scales with Dynamic Type relative to the same system text style as the font. Nothing tightens the
    /// letters: it does not take `titleM`'s -0.01em, only the hairline of tracking every Latin style carries
    /// (`ligatureFreeTracking`).
    ///
    /// The size is the app's 22 pt, as the Opening has always drawn it; the frame's 21 px is not used for the glyphs.
    public enum OpeningDedication {
        public static let size: CGFloat = 22
        /// The distance between two baselines at the default text size.
        public static let linePitch: CGFloat = 31.5
        /// Letter spacing in em: none.
        public static let trackingEm: CGFloat = 0
        public static let relativeTo: Font.TextStyle = .title2
        public static let weight: UsoolFonts.SansWeight = .semibold
        /// The weight of the gold word ("Sadaqah").
        public static let accentWeight: UsoolFonts.SansWeight = .extrabold

        public static func font(accent: Bool = false) -> Font {
            UsoolFonts.register()
            return .custom(UsoolFonts.sansName(accent ? accentWeight : weight), size: size, relativeTo: relativeTo)
        }
    }
}

extension View {
    /// The Opening dedication's line pitch (`UsoolFont.OpeningDedication.linePitch`), set with the platform's
    /// `lineHeight(.exact(points:))` and scaled with Dynamic Type like the dedication's font.
    public func usoolOpeningDedicationLineHeight() -> some View {
        modifier(
            UsoolLineHeight(
                base: UsoolFont.OpeningDedication.linePitch, relativeTo: UsoolFont.OpeningDedication.relativeTo
            )
        )
    }
}
