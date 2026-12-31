import SwiftUI
import UsoolDesign

extension View {
    /// The tick, its name and its time as one element: the tick's own sentence is what VoiceOver says, and the
    /// element covers the printed name and time too, so no visible text is left outside the accessibility tree (the
    /// audit reported it as "potentially inaccessible text" when those words were hidden). Activating it does what
    /// a tap on the tick does.
    ///
    /// Only the 44 pt tick takes a touch, so `activationPoint` (given the element's size) says where the tick's
    /// centre is. Left to default it is the element's centre, which in the stacked rows lands on the words and, in
    /// the columns at the larger sizes, outside the circle: a tap from XCUITest, Switch Control's point mode and
    /// Voice Control would reach nothing. The element is an overlay of the same size as the content, so its size is
    /// known in the same layout pass (no state to wait for) and it covers the words.
    fileprivate func prayerTickElement(
        _ tick: PrayerTick, activationPoint: @escaping (CGSize) -> CGPoint
    ) -> some View {
        accessibilityHidden(true)
            .overlay {
                GeometryReader { proxy in
                    Color.clear
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: tick.spokenText))
                        .accessibilityAddTraits(tick.state == .done ? [.isButton, .isSelected] : .isButton)
                        .accessibilityActivationPoint(activationPoint(proxy.size))
                        .accessibilityAction { tick.trigger() }
                }
            }
    }
}

/// One prayer under the card's five-across layout: the tick, then its name and time in small type. The printed name
/// and time are for the eye; VoiceOver gets the tick's own sentence for all three, as one element.
struct PrayerTickColumn: View {
    let tick: PrayerTick
    let name: String
    let time: String

    /// The prototype's gap between the circle and the name, and between the name and the time (6).
    static var gap: CGFloat { UsoolSpace.scale[3] }

    var body: some View {
        VStack(spacing: 0) {
            tick.accessibilityHidden(true)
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
        .prayerTickElement(tick) { CGPoint(x: $0.width / 2, y: PrayerTick.hitSize / 2) }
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
            tick.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                UsoolText(verbatim: name, style: .micro, color: UsoolColor.Text.onDark)
                UsoolText(verbatim: time, style: .micro, weight: .regular, color: UsoolColor.Text.onDarkMuted)
            }
            .accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .prayerTickElement(tick) { CGPoint(x: PrayerTick.hitSize / 2, y: $0.height / 2) }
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
