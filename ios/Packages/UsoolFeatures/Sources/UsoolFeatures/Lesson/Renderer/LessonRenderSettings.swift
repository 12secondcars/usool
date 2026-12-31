import UsoolUI

/// The reader's choices that change how a lesson looks. They are handed in by whoever shows the lesson (the
/// lesson screen reads them from Settings); the renderer holds no global state of its own.
public struct LessonRenderSettings: Equatable, Sendable {
    /// "Show Arabic". Off hides the Arabic of every phrase and verse behind a reveal link; the transliteration
    /// and English always stay.
    public var showArabic: Bool
    /// The reader's school, for highlighting their row in a comparison. `nil` highlights nothing.
    public var userSchool: TagSchool?

    public init(showArabic: Bool = true, userSchool: TagSchool? = nil) {
        self.showArabic = showArabic
        self.userSchool = userSchool
    }
}

/// What the renderer reports back. Navigation itself lives in the lesson screen (G3-07); every closure defaults
/// to doing nothing so a lesson can be shown on its own.
public struct LessonRenderActions {
    public var openLink: (LessonLink) -> Void
    public var openWord: (String) -> Void
    public var continueTapped: () -> Void
    public var previousTapped: () -> Void
    /// A block's id, when at least half of it scrolls into view. Nil when nobody listens: the blocks are then drawn
    /// with no visibility tracking at all.
    public var blockReached: ((String) -> Void)?
    /// The locked Reflect card's Unlock button.
    public var unlockNote: () -> Void
    /// "Step through it" on a guide lesson (G3-09), "Large steps" on the prayer walkthrough (G3-10): its title and
    /// what it opens. Nil draws no button.
    public var stepThrough: (title: String, action: () -> Void)?
    /// The "pray now" bridge at the end of the prayer walkthrough (G3-10, 10 Onboarding §3.1), while a prayer's time
    /// is in progress. Nil draws nothing.
    public var prayNow: PrayNow?

    /// The bridge's words and buttons.
    public struct PrayNow {
        public var message: String
        public var start: String
        public var later: String
        public var onStart: () -> Void
        public var onLater: () -> Void

        public init(
            message: String, start: String, later: String, onStart: @escaping () -> Void,
            onLater: @escaping () -> Void
        ) {
            self.message = message
            self.start = start
            self.later = later
            self.onStart = onStart
            self.onLater = onLater
        }
    }

    public init(
        openLink: @escaping (LessonLink) -> Void = { _ in },
        openWord: @escaping (String) -> Void = { _ in },
        continueTapped: @escaping () -> Void = {},
        previousTapped: @escaping () -> Void = {},
        blockReached: ((String) -> Void)? = nil,
        unlockNote: @escaping () -> Void = {},
        stepThrough: (title: String, action: () -> Void)? = nil,
        prayNow: PrayNow? = nil
    ) {
        self.openLink = openLink
        self.openWord = openWord
        self.continueTapped = continueTapped
        self.previousTapped = previousTapped
        self.blockReached = blockReached
        self.unlockNote = unlockNote
        self.stepThrough = stepThrough
        self.prayNow = prayNow
    }
}
