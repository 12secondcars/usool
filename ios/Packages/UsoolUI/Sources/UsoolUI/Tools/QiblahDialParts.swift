import SwiftUI
import UsoolDesign

/// Where everything on the dial sits, in points on the 300 pt dial the prototype draws. The dial scales every value
/// by its real diameter, so this is the one place the numbers live.
enum QiblahDialGeometry {
    static let base: CGFloat = 300
    static var centre: CGFloat { base / 2 }
    /// The ticks run inward from this radius.
    static let tickOuterRadius: CGFloat = 140
    static let majorTickLength: CGFloat = 12
    static let minorTickLength: CGFloat = 7
    static let majorTickWidth: CGFloat = 2
    static let minorTickWidth: CGFloat = 1
    static let tickStepDegrees = 5
    /// A long tick every 30 degrees.
    static let ticksPerMajor = 6
    /// The centre of the N, E, S and W letters.
    static let letterRadius: CGFloat = 112
    static let markerSize: CGFloat = 30
    static let markerTop: CGFloat = 4
    static let pointerWidth: CGFloat = 22
    static let pointerHeight: CGFloat = 16
    static let ringWidth: CGFloat = 1
    static let alignedRingWidth: CGFloat = 3
    /// The pill under the dial is at least this tall (and so is a 44 pt target-sized text block).
    static let pillMinHeight: CGFloat = 52
    /// The centre text wraps inside the letters.
    static var centreTextWidth: CGFloat { (letterRadius - UsoolSpace.scale[7]) * 2 }
}

/// When to speak the dial's status to VoiceOver. A compass changes many times a second; speaking each change would
/// bury everything else. The rule (G3-12, QA §4.4):
/// - the compass off says nothing and forgets the last reading;
/// - the first reading after that is spoken;
/// - entering or leaving aligned is spoken at once, whatever came before, and staying aligned is silent;
/// - otherwise at most one announcement every 2 seconds, and only when the turn is 5 degrees or more away (the
///   short way round) from the turn that was last spoken.
struct QiblahAnnouncementThrottle: Equatable {
    static let minimumInterval: TimeInterval = 2
    static let minimumChangeDegrees = 5.0

    private var lastSpokenAt: Date?
    private var lastSpokenTurn: Double?
    private var lastStatus: QiblahDial.Status?

    mutating func shouldAnnounce(status: QiblahDial.Status, turnDegrees: Double, at now: Date) -> Bool {
        guard status != .off else {
            self = QiblahAnnouncementThrottle()
            return false
        }
        let previousStatus = lastStatus
        lastStatus = status
        guard let previousStatus, let lastSpokenAt, let lastSpokenTurn else {
            speak(turn: turnDegrees, at: now)
            return true
        }
        if (previousStatus == .aligned) != (status == .aligned) {
            speak(turn: turnDegrees, at: now)
            return true
        }
        // Staying aligned says the same words again and again; the haptic and the first announcement were enough.
        if previousStatus == .aligned { return false }
        let change = Self.shortestDifference(turnDegrees, lastSpokenTurn)
        guard now.timeIntervalSince(lastSpokenAt) >= Self.minimumInterval, change >= Self.minimumChangeDegrees else {
            return false
        }
        speak(turn: turnDegrees, at: now)
        return true
    }

    private mutating func speak(turn: Double, at now: Date) {
        lastSpokenAt = now
        lastSpokenTurn = turn
    }

    /// The angle between two angles, 0 to 180, going the short way.
    private static func shortestDifference(_ first: Double, _ second: Double) -> Double {
        let gap = abs(first - second).truncatingRemainder(dividingBy: 360)
        return min(gap, 360 - gap)
    }
}

/// The green pointer above the dial: a triangle with its point down.
struct QiblahPointer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

/// The part of the dial that turns: ticks, N E S W and the Kaʿbah marker. Drawn from shapes and a `Canvas`.
struct QiblahRose: View {
    let bearingDegrees: Double
    let scale: CGFloat

    private typealias Geometry = QiblahDialGeometry

    var body: some View {
        ZStack {
            Canvas { context, size in
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                for index in 0..<(360 / Geometry.tickStepDegrees) {
                    let isMajor = index % Geometry.ticksPerMajor == 0
                    let length = isMajor ? Geometry.majorTickLength : Geometry.minorTickLength
                    let angle = Angle.degrees(Double(index * Geometry.tickStepDegrees)).radians
                    let direction = CGPoint(x: sin(angle), y: -cos(angle))
                    let outer = Geometry.tickOuterRadius * scale
                    let inner = (Geometry.tickOuterRadius - length) * scale
                    var path = Path()
                    path.move(to: CGPoint(x: centre.x + direction.x * outer, y: centre.y + direction.y * outer))
                    path.addLine(to: CGPoint(x: centre.x + direction.x * inner, y: centre.y + direction.y * inner))
                    context.stroke(
                        path,
                        with: .color(isMajor ? UsoolColor.Text.secondary : UsoolColor.Border.radioOff),
                        style: StrokeStyle(
                            lineWidth: (isMajor ? Geometry.majorTickWidth : Geometry.minorTickWidth) * scale,
                            lineCap: .round
                        )
                    )
                }
            }
            letter("N", unitX: 0, unitY: -1, color: UsoolColor.Green.s700)
            letter("E", unitX: 1, unitY: 0, color: UsoolColor.Text.secondary)
            letter("S", unitX: 0, unitY: 1, color: UsoolColor.Text.secondary)
            letter("W", unitX: -1, unitY: 0, color: UsoolColor.Text.secondary)
            marker
        }
        .frame(width: Geometry.base * scale, height: Geometry.base * scale)
        // The letters are a drawing: the dial is fixed in size, so they stop growing before they would touch the ticks.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityHidden(true)
    }

    private func letter(_ text: String, unitX: CGFloat, unitY: CGFloat, color: Color) -> some View {
        Text(verbatim: text)
            .font(UsoolFont.font(.bodyS, weight: .extrabold))
            .foregroundStyle(color)
            .position(
                x: (Geometry.centre + unitX * Geometry.letterRadius) * scale,
                y: (Geometry.centre + unitY * Geometry.letterRadius) * scale
            )
    }

    /// The Kaʿbah, at the top of the rose and then turned to the bearing about the dial's centre.
    private var marker: some View {
        QiblahKaabahMarker()
            .frame(width: Geometry.markerSize * scale, height: Geometry.markerSize * scale)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, Geometry.markerTop * scale)
            .rotationEffect(.degrees(bearingDegrees))
    }
}

/// The Kaʿbah marker: a black cube, a gold band and a gold door, in a 30 by 30 box.
struct QiblahKaabahMarker: View {
    private static let box: CGFloat = 30
    private static let body = CGRect(x: 3, y: 4, width: 24, height: 23)
    private static let band = CGRect(x: 3, y: 9, width: 24, height: 3)
    private static let door = CGRect(x: 12, y: 18, width: 6, height: 9)

    var body: some View {
        Canvas { context, size in
            let unit = size.width / Self.box
            func scaled(_ rect: CGRect) -> CGRect {
                CGRect(x: rect.minX * unit, y: rect.minY * unit, width: rect.width * unit, height: rect.height * unit)
            }
            context.fill(
                Path(roundedRect: scaled(Self.body), cornerRadius: UsoolRadius.xs * unit),
                with: .color(UsoolColor.Brand.black)
            )
            context.fill(Path(scaled(Self.band)), with: .color(UsoolColor.Brand.gold))
            context.fill(Path(scaled(Self.door)), with: .color(UsoolColor.Brand.gold))
        }
        .accessibilityHidden(true)
    }
}
