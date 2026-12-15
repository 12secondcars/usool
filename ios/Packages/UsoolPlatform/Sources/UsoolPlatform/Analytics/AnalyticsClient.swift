import Foundation

/// The answer to "Help improve Usool by sharing anonymous usage" (10 Onboarding §6, ADR 008). Not asked is `.optedOut`.
public enum AnalyticsConsent: Hashable, Sendable {
    case optedOut
    case optedIn
}

/// Opt-in, anonymous product analytics (ADR 008, ADR 026 §3.1). A caller can send only an `AnalyticsEvent`:
/// there is no string, dictionary or property parameter anywhere.
@MainActor
public protocol AnalyticsClient: AnyObject {
    /// `.optedOut` until `setConsent(.optedIn)`. Stores no consent of its own
    /// (`SettingsRepository.analyticsOptIn` does).
    var consent: AnalyticsConsent { get }
    /// `.optedIn` allows sending. `.optedOut` deletes the queue and the anonymous id; nothing queued is sent after it.
    func setConsent(_ consent: AnalyticsConsent)
    /// Queues one event. While opted out the event is dropped, not kept.
    func track(_ event: AnalyticsEvent)
    /// Reset progress (DB-5, H-32): a new random anonymous id for future events, and the queue emptied. Consent stays.
    func resetAnonymousID()
}

/// Sends what is queued now. The app calls it when the scene goes to the background (ADR 026 §3.1). Kept apart from
/// `AnalyticsClient` so features cannot call it.
@MainActor
public protocol AnalyticsFlushing: AnyObject {
    func flush() async
}

/// What the build gets when it has no project token: every call does nothing and no request can be made, whatever
/// the consent (ADR 026 §3.3). It still remembers the consent value so a settings switch reads back.
@MainActor
public final class NoOpAnalyticsClient: AnalyticsClient, AnalyticsFlushing {
    public private(set) var consent: AnalyticsConsent = .optedOut

    public init() {}

    public func setConsent(_ consent: AnalyticsConsent) { self.consent = consent }
    public func track(_ event: AnalyticsEvent) {}
    public func resetAnonymousID() {}
    public func flush() async {}
}

/// Keeps the events it is given, only while opted in as the real client does, for tests and previews in
/// `UsoolFeatures`.
@MainActor
public final class RecordingAnalyticsClient: AnalyticsClient {
    public private(set) var consent: AnalyticsConsent = .optedOut
    public private(set) var tracked: [AnalyticsEvent] = []
    public private(set) var resetCount = 0
    public private(set) var rejected: [AnalyticsEvent] = []

    public init() {}

    public func setConsent(_ consent: AnalyticsConsent) {
        self.consent = consent
        if consent == .optedOut {
            tracked = []
            rejected = []
        }
    }

    public func track(_ event: AnalyticsEvent) {
        guard consent == .optedIn else { return }
        // The same wire rules as the real client: an event it would drop is listed in `rejected`, not `tracked`.
        guard event.wire(appVersion: "1.0.0") != nil else {
            rejected.append(event)
            return
        }
        tracked.append(event)
    }

    public func resetAnonymousID() {
        resetCount += 1
        tracked = []
        rejected = []
    }
}

@MainActor
public enum AnalyticsClients {
    /// The real client when the build has a project token, otherwise the one that does nothing.
    public static func make(
        configuration: AnalyticsConfiguration?,
        sender: any RequestSending,
        appVersion: String
    ) -> any AnalyticsClient & AnalyticsFlushing {
        guard let configuration else { return NoOpAnalyticsClient() }
        return PostHogAnalyticsClient(configuration: configuration, sender: sender, appVersion: appVersion)
    }
}
