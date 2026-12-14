import SwiftUI
import UsoolDesign

/// One prayer under the card's five-across layout: the tick, then its name and time in small type. The printed name
/// and time are for the eye; VoiceOver gets the tick's own sentence, so both are hidden from it.
struct PrayerTickColumn: View {
    let tick: PrayerTick
    let name: String
    let time: String

    /// The prototype's gap between the circle and the name, and between the name and the time (6).
    static var gap: CGFloat { UsoolSpace.scale[3] }

    var body: some View {
        VStack(spacing: 0) {
            tick
            VStack(spacing: Self.gap) {
                UsoolText(verbatim: name, style: .micro, color: UsoolColor.Text.onDark, alignment: .center)
                UsoolText(
                    verbatim: time, style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted,
                    alignment: .center
                )
            }
            .accessibilityHidden(true)
            // The circle sits in a 44 pt hit area; take back the part below the circle so the visible gap is `gap`.
            .padding(.top, Self.gap - PrayerTick.hitInset)
        }
        .frame(maxWidth: .infinity)
    }
}

/// One prayer in the stacked layout (from the first accessibility size): the tick, with the name and, under it, the
/// time. Putting the time under the name, not beside it, keeps every word whole at the largest sizes.
struct PrayerTickRow: View {
    let tick: PrayerTick
    let name: String
    let time: String

    static var gap: CGFloat { UsoolSpace.scale[6] }

    var body: some View {
        HStack(spacing: Self.gap) {
            tick
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                UsoolText(verbatim: name, style: .micro, color: UsoolColor.Text.onDark)
                UsoolText(verbatim: time, style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted)
            }
            .accessibilityHidden(true)
            Spacer(minLength: 0)
        }
    }
}

/// The five ticks: in one row at the default size, as rows from the first accessibility size.
struct PrayerTickList: View {
    let ticks: [PrayerTick]
    let prayers: [NextPrayerCard.Prayer]
    let isStacked: Bool

    /// Between the rows. The ticks are 44 pt targets and 03 §9 asks for at least 8 pt between targets.
    static var rowSpacing: CGFloat { UsoolSpace.scale[4] }
    /// Between the columns (the prototype's 8).
    static var columnSpacing: CGFloat { UsoolSpace.scale[4] }

    var columns: [PrayerTickColumn] {
        zip(ticks, prayers).map { PrayerTickColumn(tick: $0, name: $1.name, time: $1.time) }
    }

    var rows: [PrayerTickRow] {
        zip(ticks, prayers).map { PrayerTickRow(tick: $0, name: $1.name, time: $1.time) }
    }

    var body: some View {
        if isStacked {
            VStack(spacing: Self.rowSpacing) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in row }
            }
        } else {
            HStack(alignment: .top, spacing: Self.columnSpacing) {
                ForEach(Array(columns.enumerated()), id: \.offset) { _, column in column }
            }
        }
    }
}
