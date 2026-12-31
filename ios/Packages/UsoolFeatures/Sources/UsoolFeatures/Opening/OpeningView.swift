import OSLog
import SwiftUI
import UsoolDomain
import UsoolUI

/// The words on the Opening (docs/09 §7.1, app catalog keys `opening.*`).
struct OpeningContent: Equatable {
    let bismillah: String
    let wordmark: String
    let dedication: String
    let sadaqahJariyah: String
    let loadingLabel: String
    let begin: String
    let firstTime: String
    /// The begin button's words after a failed startup (09 §7.7 `error.startupFailed`).
    let tryAgain: String

    init(copy: AppCopy) {
        bismillah = copy("opening.bismillah")
        wordmark = Self.appName
        dedication = copy("opening.dedication")
        sadaqahJariyah = copy("opening.sadaqahJariyah")
        loadingLabel = copy("opening.loadingLabel")
        begin = copy("opening.begin")
        firstTime = copy("opening.firstTime")
        tryAgain = copy("error.startupFailed.action")
    }

    /// The app's name, the same in every language.
    static let appName = "Usool"
}

/// What the startup has told the Opening so far.
enum OpeningReadiness: Equatable {
    case loading
    case ready(firstLaunch: Bool)
    case failed
}

/// G3-02, PRD §6.0: the dedication, on every cold launch and after 30 minutes away. It moves on by itself (see
/// `OpeningModel`); a tap anywhere, the begin button or the Welcome link moves on early.
struct OpeningView: View {
    private let content: OpeningContent
    private let readiness: OpeningReadiness
    private let onFinish: (Bool) -> Void
    private let onRetry: () -> Void
    @State private var model: OpeningModel
    /// The first frame: everything is timed from here, on a clock the device time cannot move.
    @State private var start = ContinuousClock.now

    init(
        content: OpeningContent, readiness: OpeningReadiness, autoAdvance: Bool = true,
        onRetry: @escaping () -> Void = {},
        onFinish: @escaping (_ firstLaunch: Bool) -> Void
    ) {
        self.onRetry = onRetry
        self.content = content
        _model = State(initialValue: OpeningModel(autoAdvance: autoAdvance))
        self.readiness = readiness
        self.onFinish = onFinish
    }

    private var elapsed: Duration { ContinuousClock.now - start }

    var body: some View {
        SplashDedication(
            bismillah: content.bismillah, wordmark: content.wordmark, dedication: content.dedication,
            sadaqahJariyah: content.sadaqahJariyah, loadingLabel: content.loadingLabel,
            begin: model.showsRetry
                ? SplashAction(title: content.tryAgain) { retry() }
                : SplashAction(title: content.begin) { model.tap(at: elapsed) },
            firstTime: model.showsWelcomeLink ? SplashAction(title: content.firstTime) { model.tap(at: elapsed) } : nil
        )
        .contentShape(Rectangle())
        .onTapGesture { model.tap(at: elapsed) }
        .onAppear { OpeningSignpost.appeared() }
        .onChange(of: readiness, initial: true) { _, readiness in report(readiness) }
        .onChange(of: model.result) { _, result in
            guard let result else { return }
            OpeningSignpost.routed()
            onFinish(result.firstLaunch)
        }
        .task { await checkAtTheRouteTimes() }
    }

    private func retry() {
        model.retry()
        onRetry()
    }

    private func report(_ readiness: OpeningReadiness) {
        switch readiness {
        case .loading: break
        case let .ready(firstLaunch): model.ready(at: elapsed, firstLaunch: firstLaunch)
        case .failed: model.failed()
        }
    }

    /// Readiness after 2.0 s routes when it arrives; these two checks cover readiness before 2.0 s and the cap.
    private func checkAtTheRouteTimes() async {
        let clock = ContinuousClock()
        for checkpoint in [Opening.minimumDisplay, Opening.hardCap] {
            do { try await clock.sleep(until: start + checkpoint) } catch { return }
            model.tick(elapsed)
        }
    }
}

/// Launch-time marks for Instruments and the G4-03 launch metrics.
private enum OpeningSignpost {
    private static let signposter = OSSignposter(subsystem: "Usool", category: "Launch")

    static func appeared() { signposter.emitEvent("OpeningAppeared") }
    static func routed() { signposter.emitEvent("OpeningRouted") }
}
