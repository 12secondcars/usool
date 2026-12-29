import SwiftUI
import UsoolDesign

/// The qiblah card on the Prayer tab: a small compass with an N and a needle at the bearing, the bearing, the
/// nearest compass point, the distance and "Open the compass". The whole card is one button; the little compass is
/// decoration, so VoiceOver hears the numbers in words ("Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is
/// 10,496 km away") and the action as the hint. Everything is a value from the caller; the card reads no sensor and
/// has no live heading.
public struct QiblahMiniCard: View {
    let bearingDegrees: Double
    let direction: CompassPoint
    let distanceKm: Double
    private let onOpen: () -> Void
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - bearingDegrees: the qiblah's bearing from north; also turns the needle.
    ///   - direction: the nearest compass point, shown as "from north, NE".
    ///   - distanceKm: the great-circle distance to the Kaʿbah in kilometres.
    ///   - onOpen: opens the compass screen.
    public init(
        bearingDegrees: Double, direction: CompassPoint, distanceKm: Double,
        onOpen: @escaping () -> Void
    ) {
        self.bearingDegrees = bearingDegrees
        self.direction = direction
        self.distanceKm = distanceKm
        self.onOpen = onOpen
    }

    func bearingText(locale: Locale) -> String { QiblahMiniCardBody.bearingText(bearingDegrees, locale: locale) }
    var directionText: String { QiblahMiniCardBody.directionText(direction) }
    func distanceText(locale: Locale) -> String { QiblahMiniCardBody.distanceText(distanceKm, locale: locale) }
    var actionText: String { QiblahMiniCardBody.actionText }
    var hintText: String { actionText }

    /// "Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is 10,496 km away".
    func labelText(locale: Locale) -> String {
        let bearing = QiblahFormat.spokenBearing(bearingDegrees, direction: direction, locale: locale)
        let distance = distanceText(locale: locale)
        return UsoolCatalog.string("QiblahMiniCard.spoken", defaultValue: "\(bearing). \(distance)", locale: locale)
    }

    func trigger() { onOpen() }

    public var body: some View {
        Button {
            trigger()
        } label: {
            Color.clear.accessibilityHidden(true)
        }
        .buttonStyle(
            QiblahMiniCardStyle(bearingDegrees: bearingDegrees, direction: direction, distanceKm: distanceKm)
        )
        .accessibilityLabel(Text(verbatim: labelText(locale: locale)))
        .accessibilityHint(Text(verbatim: hintText))
        // Voice Control and Full Keyboard Access say what the button shows.
        .accessibilityInputLabels([actionText])
    }
}

/// The card in a fixed state. The button style draws it, and previews and snapshots use it for pressed and disabled.
struct QiblahMiniCardBody: View {
    let bearingDegrees: Double
    let direction: CompassPoint
    let distanceKm: Double
    let isPressed: Bool
    let isEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    /// The card is a tall target, never under 44 pt.
    static var minimumHeight: CGFloat { 44 }
    private static var disabledOpacity: Double { 0.5 }
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The dial goes above the text at every accessibility size, where the text needs the width. Below them it sits
    /// beside the number, unless the number does not fit in the room the dial leaves (see `QiblahMiniBearingLayout`):
    /// then it goes above too. For the 54.6° of the fixture that never happens at 162 or 176 pt.
    static func stacksDial(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    static func bearingText(_ degrees: Double, locale: Locale) -> String {
        QiblahFormat.degrees(QiblahFormat.bearing(degrees, fractionDigits: 1), fractionDigits: 1, locale: locale)
    }

    static func directionText(_ direction: CompassPoint) -> String {
        let point = direction.abbreviation
        return String(localized: "from north, \(point)", bundle: .module)
    }

    static func distanceText(_ kilometres: Double, locale: Locale) -> String {
        let distance = QiblahFormat.kilometres(kilometres, locale: locale)
        return String(localized: "The Kaʿbah is \(distance) away", bundle: .module, locale: locale)
    }

    static var actionText: String { String(localized: "Open the compass", bundle: .module) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CardVariant.standard.cornerRadius, style: .continuous)
        Card {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                UsoolText(
                    verbatim: String(localized: "Qiblah", bundle: .module), style: .kicker,
                    color: UsoolColor.Green.s700
                )
                dialAndBearing
                UsoolText(
                    verbatim: Self.distanceText(distanceKm, locale: locale), style: .micro, weight: .regular,
                    color: UsoolColor.Text.muted
                )
                UsoolText(
                    verbatim: Self.actionText, style: .caption, weight: .bold, color: UsoolColor.Green.s700
                )
            }
        }
        .frame(minHeight: Self.minimumHeight)
        .contentShape(shape)
        .usoolFocusRing(shape)
        .opacity(isEnabled ? (isPressed ? UsoolMotion.pressOpacity : 1) : Self.disabledOpacity)
        .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }

    /// The dial sits beside the number. It goes above it at the accessibility sizes, and at any size where the number
    /// does not fit in the room the dial leaves (a three-digit bearing such as "295.2°" in a half-width card at the
    /// biggest sizes below the accessibility ones), so the number is never broken in the middle. A hidden probe of
    /// the number tells the layout its width.
    private var dialAndBearing: some View {
        QiblahMiniBearingLayout(
            spacing: UsoolSpace.scale[5], stackedSpacing: UsoolSpace.scale[4],
            alwaysStacked: Self.stacksDial(for: dynamicTypeSize)
        ) {
            QiblahMiniDial(bearingDegrees: bearingDegrees)
            bearingLines
            UsoolText(
                verbatim: Self.bearingText(bearingDegrees, locale: locale), style: .titleS, weight: .extrabold
            )
            .fixedSize()
            .hidden()
            .accessibilityHidden(true)
            .layoutValue(key: QiblahStatsProbeKey.self, value: true)
        }
    }

    private var bearingLines: some View {
        VStack(alignment: .leading, spacing: 0) {
            UsoolText(
                verbatim: Self.bearingText(bearingDegrees, locale: locale), style: .titleS, weight: .extrabold
            )
            UsoolText(
                verbatim: Self.directionText(direction), style: .micro, weight: .regular,
                color: UsoolColor.Text.muted
            )
        }
        // The caption wraps under the number ("from north," / "NE") rather than widening the card.
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The mini dial and the bearing text, side by side or one above the other. The children are the dial, the text and a
/// hidden probe of the bearing (marked with `QiblahStatsProbeKey`). Side by side, the text gets what the dial leaves;
/// the layout stacks when `alwaysStacked`, or when the probe, which cannot break, is wider than that.
struct QiblahMiniBearingLayout: Layout {
    /// The gap between the dial and the text when they are side by side.
    let spacing: CGFloat
    /// The gap between them when the dial is above the text.
    let stackedSpacing: CGFloat
    let alwaysStacked: Bool

    private struct Parts {
        let dial: LayoutSubview
        let text: LayoutSubview
        let probe: LayoutSubview
    }

    private func parts(_ subviews: Subviews) -> Parts? {
        let real = subviews.filter { !$0[QiblahStatsProbeKey.self] }
        guard real.count == 2, let probe = subviews.first(where: { $0[QiblahStatsProbeKey.self] }) else { return nil }
        return Parts(dial: real[0], text: real[1], probe: probe)
    }

    /// Whether the dial goes above the text: always when asked, and otherwise when the number, which cannot break,
    /// does not fit in what the dial leaves.
    static func stacks(
        dialWidth: CGFloat, spacing: CGFloat, probeWidth: CGFloat, available: CGFloat, alwaysStacked: Bool
    ) -> Bool {
        alwaysStacked || QiblahProbeFit.overflows(width: dialWidth + spacing + probeWidth, room: available)
    }

    private func isStacked(width: CGFloat, _ parts: Parts) -> Bool {
        Self.stacks(
            dialWidth: parts.dial.sizeThatFits(.unspecified).width, spacing: spacing,
            probeWidth: parts.probe.sizeThatFits(.unspecified).width, available: width, alwaysStacked: alwaysStacked
        )
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let parts = parts(subviews) else { return .zero }
        let dial = parts.dial.sizeThatFits(.unspecified)
        guard let width = proposal.width else {
            let text = parts.text.sizeThatFits(.unspecified)
            return CGSize(width: dial.width + spacing + text.width, height: max(dial.height, text.height))
        }
        if isStacked(width: width, parts) {
            let text = parts.text.sizeThatFits(ProposedViewSize(width: width, height: nil))
            return CGSize(width: max(dial.width, text.width), height: dial.height + stackedSpacing + text.height)
        }
        let text = parts.text.sizeThatFits(ProposedViewSize(width: width - dial.width - spacing, height: nil))
        return CGSize(width: dial.width + spacing + text.width, height: max(dial.height, text.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let parts = parts(subviews) else { return }
        parts.probe.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: 0, height: 0))
        let dial = parts.dial.sizeThatFits(.unspecified)
        if isStacked(width: bounds.width, parts) {
            let text = parts.text.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            parts.dial.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(dial))
            parts.text.place(
                at: CGPoint(x: bounds.minX, y: bounds.minY + dial.height + stackedSpacing), anchor: .topLeading,
                proposal: ProposedViewSize(width: bounds.width, height: text.height)
            )
            return
        }
        let textWidth = bounds.width - dial.width - spacing
        let text = parts.text.sizeThatFits(ProposedViewSize(width: textWidth, height: nil))
        let height = max(dial.height, text.height)
        parts.dial.place(
            at: CGPoint(x: bounds.minX, y: bounds.minY + (height - dial.height) / 2), anchor: .topLeading,
            proposal: ProposedViewSize(dial)
        )
        parts.text.place(
            at: CGPoint(x: bounds.minX + dial.width + spacing, y: bounds.minY + (height - text.height) / 2),
            anchor: .topLeading, proposal: ProposedViewSize(width: textWidth, height: text.height)
        )
    }
}

/// Where everything on the mini dial sits, in points, from the prototype's 44 by 44 frame (`Times.dc.html`): a ring of
/// radius 20 (2 pt in from the edge), a needle 16 pt each way from the centre and 4 pt either side, and the N at the
/// top. The N is 12 pt (the frame's 7 pt is under the 12 pt minimum).
enum QiblahMiniDialGeometry {
    static let size: CGFloat = 44
    static let ringInset: CGFloat = 2
    static let ringWidth: CGFloat = 1
    static let needleLength: CGFloat = 16
    static let needleHalfWidth: CGFloat = 4
    /// The centre of the N, from the top of the dial.
    static let letterCentreY: CGFloat = 7
}

/// The little compass: decoration that repeats the numbers beside it, so VoiceOver skips it.
struct QiblahMiniDial: View {
    let bearingDegrees: Double

    var body: some View {
        QiblahMiniDialDrawing(bearingDegrees: bearingDegrees).accessibilityHidden(true)
    }
}

/// What the dial draws, with no accessibility modifier, so a test can read the elements it would expose.
struct QiblahMiniDialDrawing: View {
    let bearingDegrees: Double

    private typealias Geometry = QiblahMiniDialGeometry

    var body: some View {
        ZStack {
            // Ring, tint and needle are hidden from accessibility, so the letter is the dial's one element and its
            // frame is the letter's own box. A parent that combines the dial would otherwise get the union of these,
            // and the turned needle makes that 61 pt square at 54.6 degrees: the audit read all of it as the N.
            ZStack {
                Circle().inset(by: Geometry.ringInset).fill(UsoolColor.Surface.greenTint)
                Circle().inset(by: Geometry.ringInset).stroke(UnitBlocks.silentColor, lineWidth: Geometry.ringWidth)
                Canvas { context, size in
                    let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                    // Turned inside the drawing, not with `rotationEffect`: that grows the view's frame to the
                    // turned square (61 pt at 54.6 degrees), and a parent that combines the dial reads that frame.
                    context.translateBy(x: centre.x, y: centre.y)
                    context.rotate(by: .degrees(bearingDegrees))
                    context.translateBy(x: -centre.x, y: -centre.y)
                    var north = Path()
                    north.move(to: CGPoint(x: centre.x, y: centre.y - Geometry.needleLength))
                    north.addLine(to: CGPoint(x: centre.x + Geometry.needleHalfWidth, y: centre.y))
                    north.addLine(to: CGPoint(x: centre.x - Geometry.needleHalfWidth, y: centre.y))
                    north.closeSubpath()
                    var tail = Path()
                    tail.move(to: CGPoint(x: centre.x, y: centre.y + Geometry.needleLength))
                    tail.addLine(to: CGPoint(x: centre.x - Geometry.needleHalfWidth, y: centre.y))
                    tail.addLine(to: CGPoint(x: centre.x + Geometry.needleHalfWidth, y: centre.y))
                    tail.closeSubpath()
                    context.fill(north, with: .color(UsoolColor.Brand.green))
                    context.fill(tail, with: .color(UnitBlocks.silentColor))
                }
            }
            .accessibilityHidden(true)
            // After the needle, so the needle never covers it. It stays upright: north does not move.
            Text(verbatim: "N")
                .font(UsoolFont.font(.micro))
                .foregroundStyle(UsoolColor.Text.muted)
                .position(x: Geometry.size / 2, y: Geometry.letterCentreY)
        }
        .frame(width: Geometry.size, height: Geometry.size)
        // The N is a drawing: the dial does not grow with the text, so the letter stops before it would not fit.
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

struct QiblahMiniCardStyle: ButtonStyle {
    let bearingDegrees: Double
    let direction: CompassPoint
    let distanceKm: Double
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        QiblahMiniCardBody(
            bearingDegrees: bearingDegrees, direction: direction, distanceKm: distanceKm,
            isPressed: configuration.isPressed, isEnabled: isEnabled
        )
    }
}

#if DEBUG
@MainActor private func previewCard(@ViewBuilder _ content: (QiblahMiniCard) -> some View) -> some View {
    content(
        QiblahMiniCard(
            bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
            distanceKm: PreviewSamples.qiblahDistanceKm, onOpen: {}
        )
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Default") { previewCard { $0 } }

#Preview("Half width") { previewCard { $0.frame(width: 176) } }

#Preview("Pressed") {
    QiblahMiniCardBody(
        bearingDegrees: PreviewSamples.qiblahBearing, direction: .northEast,
        distanceKm: PreviewSamples.qiblahDistanceKm, isPressed: true, isEnabled: true
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Disabled") { previewCard { $0.disabled(true) } }

#Preview("AX5") { ScrollView { previewCard { $0 } }.dynamicTypeSize(.accessibility5) }
#endif
