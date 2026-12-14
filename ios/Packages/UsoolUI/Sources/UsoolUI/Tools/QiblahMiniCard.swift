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
        return "\(bearing). \(distance)"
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

    /// The dial sits beside the number at every text size except the accessibility ones, where the text needs the
    /// width and the dial goes above it. The width of the card does not decide: 162 pt and 176 pt lay out alike.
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

    @ViewBuilder private var dialAndBearing: some View {
        if Self.stacksDial(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                QiblahMiniDial(bearingDegrees: bearingDegrees)
                bearingLines
            }
        } else {
            HStack(spacing: UsoolSpace.scale[5]) {
                QiblahMiniDial(bearingDegrees: bearingDegrees)
                bearingLines
            }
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

    private typealias Geometry = QiblahMiniDialGeometry

    var body: some View {
        ZStack {
            Circle().inset(by: Geometry.ringInset).fill(UsoolColor.Surface.greenTint)
            Circle().inset(by: Geometry.ringInset).stroke(UnitBlocks.silentColor, lineWidth: Geometry.ringWidth)
            Canvas { context, size in
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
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
            .rotationEffect(.degrees(bearingDegrees))
            // After the needle, so the needle never covers it. It stays upright: north does not move.
            Text(verbatim: "N")
                .font(UsoolFont.font(.micro))
                .foregroundStyle(UsoolColor.Text.muted)
                .position(x: Geometry.size / 2, y: Geometry.letterCentreY)
        }
        .frame(width: Geometry.size, height: Geometry.size)
        // The N is a drawing: the dial does not grow with the text, so the letter stops before it would not fit.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityHidden(true)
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
private func previewCard(@ViewBuilder _ content: (QiblahMiniCard) -> some View) -> some View {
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
