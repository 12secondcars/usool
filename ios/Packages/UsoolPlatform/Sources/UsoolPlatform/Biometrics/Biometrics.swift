import Foundation

public enum BiometricsAvailability: Hashable, Sendable {
    /// A passcode is set; the case is what the system offers first.
    case faceID, touchID, opticID, passcodeOnly
    /// No passcode is set (`LAError.passcodeNotSet`). Nothing can unlock.
    case noPasscode
    /// The check cannot run for another reason (no interaction allowed, an invalid context, an unknown error).
    /// Nothing can unlock now; ask again next time.
    case unavailable
}

public enum AuthenticationResult: Hashable, Sendable {
    /// The system confirmed the device owner. The only case that may unlock anything.
    case authenticated
    /// The person, the system or the app cancelled. Stays locked.
    case cancelled
    /// The attempt did not succeed. Stays locked.
    case failed
    /// The check could not start (no passcode, no biometry set up, no interaction allowed). Stays locked.
    case unavailable
}

/// The device-owner check behind `NotesLockGate` (G2-21, SP-9): biometrics first, the device passcode as fallback.
///
/// What belongs here for SP-9: a result of `.authenticated` only after the system's evaluation succeeded, and every
/// cancel, error or unknown outcome mapped to a result that leaves things locked. What belongs to the feature
/// (G2-21): the locked, unlocking, unlocked and hidden states, covering the notes in the app switcher snapshot,
/// hiding them from VoiceOver while locked, locking again when the app goes to the background, and the store file's
/// complete file protection.
@MainActor
public protocol Biometrics: AnyObject {
    /// Asked every time; Apple says not to rely on the answer for long.
    ///
    /// `.faceID`, `.touchID`, `.opticID`, `.passcodeOnly`: the lock can be turned on and can unlock.
    /// `.noPasscode` or `.unavailable` with the lock off: the setting is not offered. With the lock on: the notes
    /// stay locked, never shown; whether Settings still lets the person turn the lock off is an open product
    /// decision (H-41 (13)). Never read either case as "nothing to unlock with, so open".
    func availability() -> BiometricsAvailability
    /// `LAPolicy.deviceOwnerAuthentication`; `reason` is the catalog's `faceID.reason` ("Unlock your private notes.").
    func authenticate(reason: String) async -> AuthenticationResult
}

/// Answers from a script, in order, for tests and previews. When the script runs out it answers `.failed`, so a
/// test that forgot to script an unlock never gets one.
@MainActor
public final class ScriptedBiometrics: Biometrics {
    public var scriptedAvailability: BiometricsAvailability
    public private(set) var reasons: [String] = []
    private var results: [AuthenticationResult]

    public init(availability: BiometricsAvailability = .faceID, results: [AuthenticationResult] = []) {
        scriptedAvailability = availability
        self.results = results
    }

    public func availability() -> BiometricsAvailability {
        scriptedAvailability
    }

    public func authenticate(reason: String) async -> AuthenticationResult {
        reasons.append(reason)
        guard !results.isEmpty else { return .failed }
        return results.removeFirst()
    }
}
