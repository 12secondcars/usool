#if DEBUG
/// Builds `NextPrayerCard.Prayer` values from the generated samples (see `PrayerG2PreviewSamples.swift`). It only
/// picks among generated strings; it writes none.
extension PreviewSamples {
    /// The state of prayer `index` when `doneCount` prayers are marked and prayer `nextIndex` is the next one: the
    /// marked ones are done, up to the next one is todo, the rest have not started.
    static func prayerState(_ index: Int, doneCount: Int = 2, nextIndex: Int = 2) -> PrayerTickState {
        if index < doneCount { return .done }
        return index <= nextIndex ? .todo : .notStarted
    }

    /// The sentence VoiceOver says for prayer `index` in `state`. With `hanafi`, ʿAsr (index 2) carries the Hanafi time.
    static func prayerSpoken(_ state: PrayerTickState, _ index: Int, hanafi: Bool = false) -> String {
        if hanafi, index == 2 {
            switch state {
            case .done: return hanafiAsrSpokenDone
            case .todo: return hanafiAsrSpokenTodo
            case .notStarted: return hanafiAsrSpokenNotStarted
            }
        }
        switch state {
        case .done: return prayerSpokenDone[index]
        case .todo: return prayerSpokenTodo[index]
        case .notStarted: return prayerSpokenNotStarted[index]
        }
    }

    /// The time printed under prayer `index`'s tick (ʿAsr shows the Hanafi time when `hanafi`).
    static func prayerPrintedTime(_ index: Int, hanafi: Bool = false) -> String {
        hanafi && index == 2 ? hanafiAsrShortTime : prayerShortTimes[index]
    }

    /// The day's five prayers as the next-prayer card takes them.
    static func nextCardPrayers(
        doneCount: Int = 2, nextIndex: Int = 2, hanafi: Bool = false
    ) -> [NextPrayerCard.Prayer] {
        (0..<5).map { index in
            let state = prayerState(index, doneCount: doneCount, nextIndex: nextIndex)
            return NextPrayerCard.Prayer(
                id: prayerNames[index], name: prayerNames[index],
                time: prayerPrintedTime(index, hanafi: hanafi), state: state,
                spokenText: prayerSpoken(state, index, hanafi: hanafi)
            )
        }
    }
}
#endif
