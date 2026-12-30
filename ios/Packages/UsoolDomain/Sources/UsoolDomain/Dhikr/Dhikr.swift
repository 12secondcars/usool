import Foundation

/// The Daily remembrance counter on Today (PRD §6.3): "Send blessings on the Prophet ﷺ, ten times", shown as
/// "{count}/10".
///
/// The repository keeps a running total of taps for the local day (`DhikrRepository`, no wrap); a new day starts at
/// 0, which is how the counter resets at local midnight. The Today feature passes every tap to the repository and
/// shows `display(total:)`. This rule has no clock of its own.
public enum Dhikr {
    /// How many times the remembrance asks for (PRD §6.3, "ten times"; the counter's "/10").
    public static let target = 10

    /// The number the counter shows for the day's running total of taps, from 0 to `target`.
    ///
    /// The cycle is `target + 1` taps long: totals 0 to 10 show 0 to 10, the tap after 10 shows 0, and counting
    /// starts again (11 shows 0, 12 shows 1, 21 shows 10, 22 shows 0). This is PRD §6.3 ("0 to 10, tap to add,
    /// wraps after 10"), docs/11 ("wraps to 0 after 10"), QA §4.4 ("wraps 10 → 0") and the Home frame's tap
    /// handler (`count >= 10 ? 0 : count + 1`), which all agree. A negative total cannot happen; it shows 0.
    public static func display(total: Int) -> Int {
        max(total, 0) % (target + 1)
    }
}
