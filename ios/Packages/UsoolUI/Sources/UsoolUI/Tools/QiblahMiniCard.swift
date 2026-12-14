import SwiftUI
import UsoolDesign

/// The qiblah card on the Prayer tab: a small compass with an N and a needle at the bearing, the bearing, the
/// nearest compass point, the distance and "Open the compass". The whole card is one button; the little compass is
/// decoration, so VoiceOver hears the numbers in words ("Qiblah, 54.6 degrees from north, north-east. The Kaʿbah is
/// 10,496 km away") and the action as the hint. Everything is a value from the caller; the card reads no sensor and
/// has no live heading.
public struct QiblahMiniCard: View {
    let bearingDegrees: Double
    let direction: QiblahStats.CompassPoint
    let distanceKm: Double
    private let onOpen: () -> Void
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - bearingDegrees: the qiblah's bearing from north; also turns the needle.
    ///   - direction: the nearest compass point, shown as "from north, NE".
    ///   - distanceKm: the great-circle distance to the Kaʿbah in kilometres.
    ///   - onOpen: opens the compass screen.
    public init(
        bearingDegrees: Double, direction: QiblahStats.CompassPoint, distanceKm: Double,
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
        let bearing = QiblahFormat.number(bearingDegrees, fractionDigits: 1, locale: locale)
        let spoken = direction.spokenName
        let distance = distanceText(locale: locale)
        return String(
            localized: "Qiblah, \(bearing) degrees from north, \(spoken). \(distance)", bundle: .module, locale: locale
        )
    }

    /// Guarded here as well as by `.disabled`, so the rule holds wherever the card is hosted.
    func trigger(isEnabled: Bool = true) {
        guard isEnabled else { return }
        onOpen()
    }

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
    }
}

/// The card in a fixed state. The button style draws it, and previews and snapshots use it for pressed and disabled.
struct QiblahMiniCardBody: View {
    let bearingDegrees: Double
    let direction: QiblahStats.CompassPoint
    let distanceKm: Double
    let isPressed: Bool
    let isEnabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    /// The little compass is a picture of the same numbers the text gives.
    static var dialIsDecorative: Bool { true }
    /// The card is a tall target, never under 44 pt.
    static var minimumHeight: CGFloat { 44 }
    /// 56 pt in the prototype's 44 pt frame would not hold a 12 pt N, so the dial is a little larger.
    private static var dialSize: CGFloat { 52 }
    /// The needle is shorter than the prototype's so its tip stays clear of the N.
    private static var needleLength: CGFloat { dialSize * 0.26 }
    private static var needleHalfWidth: CGFloat { dialSize * 0.09 }
    private static var disabledOpacity: Double { 0.5 }

    static func needleRotation(forBearing degrees: Double) -> Angle { .degrees(degrees) }

    static func bearingText(_ degrees: Double, locale: Locale) -> String {
        QiblahFormat.degrees(degrees, fractionDigits: 1, locale: locale)
    }

    static func directionText(_ direction: QiblahStats.CompassPoint) -> String {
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
                // Beside the text when there is room; above it in the narrow half-width card.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: UsoolSpace.scale[5]) {
                        miniDial
                        bearingLines
                    }
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                        miniDial
                        bearingLines
                    }
                }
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
    }

    private var miniDial: some View {
        ZStack {
            Circle().fill(UsoolColor.Surface.greenTint)
            Circle().strokeBorder(UnitBlocks.silentColor, lineWidth: 1)
            Text(verbatim: "N")
                .font(UsoolFont.font(.micro))
                .foregroundStyle(UsoolColor.Text.muted)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, UsoolSpace.scale[1])
            Canvas { context, size in
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                var north = Path()
                north.move(to: CGPoint(x: centre.x, y: centre.y - Self.needleLength))
                north.addLine(to: CGPoint(x: centre.x + Self.needleHalfWidth, y: centre.y))
                north.addLine(to: CGPoint(x: centre.x - Self.needleHalfWidth, y: centre.y))
                north.closeSubpath()
                var tail = Path()
                tail.move(to: CGPoint(x: centre.x, y: centre.y + Self.needleLength))
                tail.addLine(to: CGPoint(x: centre.x - Self.needleHalfWidth, y: centre.y))
                tail.addLine(to: CGPoint(x: centre.x + Self.needleHalfWidth, y: centre.y))
                tail.closeSubpath()
                context.fill(north, with: .color(UsoolColor.Brand.green))
                context.fill(tail, with: .color(UnitBlocks.silentColor))
            }
            .rotationEffect(Self.needleRotation(forBearing: bearingDegrees))
        }
        .frame(width: Self.dialSize, height: Self.dialSize)
        // The N is a drawing: the dial does not grow with the text, so the letter stops before it would not fit.
        .dynamicTypeSize(...DynamicTypeSize.large)
        // The text beside it has the same numbers; the picture adds nothing for VoiceOver.
        .accessibilityHidden(Self.dialIsDecorative)
    }
}

struct QiblahMiniCardStyle: ButtonStyle {
    let bearingDegrees: Double
    let direction: QiblahStats.CompassPoint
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
