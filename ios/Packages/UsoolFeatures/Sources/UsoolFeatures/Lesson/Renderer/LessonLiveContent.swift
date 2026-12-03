import UsoolContent

/// Content the renderer cannot produce itself because it needs live data: today's prayer times, today's nisab, the
/// zakah calculator's arithmetic. The screen that has the data (G3-11, G3-13) hands the renderer a closure that
/// returns a view for each kind. With no closure these draw nothing. The renderer holds no times, no nisab figures
/// and no zakah arithmetic.
public enum LessonLiveContent: Equatable, Sendable {
    /// The day's five prayer times, drawn at the top of a `prayerTimes` lesson.
    case prayerTimes
    /// The `nisab` block: today's nisab values.
    case nisab
    /// The `zakatCalculator` block.
    case zakatCalculator

    init?(blockType: BlockType) {
        switch blockType {
        case .nisab: self = .nisab
        case .zakatCalculator: self = .zakatCalculator
        default: return nil
        }
    }

    init?(_ presentation: BlockPresentation) {
        guard case let .live(type) = presentation else { return nil }
        self.init(blockType: type)
    }
}
