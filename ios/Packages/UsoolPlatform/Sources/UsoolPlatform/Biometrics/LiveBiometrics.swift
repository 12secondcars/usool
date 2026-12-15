import Foundation
import LocalAuthentication

/// What `canEvaluatePolicy` told us, in plain values.
struct DeviceOwnerPreflight: Equatable {
    enum Biometry: Equatable {
        case none, touchID, faceID, opticID
    }

    var canEvaluate: Bool
    var biometry: Biometry
    /// `LAError` code when `canEvaluate` is false.
    var errorCode: Int?
}

/// The two LocalAuthentication calls, behind a protocol so tests can script them.
@MainActor
protocol DeviceOwnerCheck {
    func preflight() -> DeviceOwnerPreflight
    /// Returns when the system confirmed the owner; throws otherwise.
    func evaluate(reason: String) async throws
}

/// `LAContext` with `LAPolicy.deviceOwnerAuthentication`. From LocalAuthentication's `LAContext.h`: "Biometric or
/// passcode authentication is required. If the biometry is available, enrolled and not locked out, users are asked
/// for it first. Otherwise they are asked to enter device passcode. If passcode is not enabled, policy evaluation
/// will fail with LAErrorPasscodeNotSet." And of `canEvaluatePolicy`: "Applications should consume the returned
/// value immediately and avoid relying on it for an extensive period of time", so each call here makes a new
/// `LAContext` and nothing is stored.
@MainActor
struct LAContextDeviceOwnerCheck: DeviceOwnerCheck {
    static let policy = LAPolicy.deviceOwnerAuthentication

    func preflight() -> DeviceOwnerPreflight {
        let context = LAContext()
        var error: NSError?
        let can = context.canEvaluatePolicy(Self.policy, error: &error)
        let biometry: DeviceOwnerPreflight.Biometry = switch context.biometryType {
        case .faceID: .faceID
        case .touchID: .touchID
        case .opticID: .opticID
        default: .none
        }
        let code = error.flatMap { $0.domain == LAError.errorDomain ? $0.code : nil }
        return DeviceOwnerPreflight(canEvaluate: can, biometry: biometry, errorCode: code)
    }

    func evaluate(reason: String) async throws {
        let context = LAContext()
        let succeeded = try await context.evaluatePolicy(Self.policy, localizedReason: reason)
        guard succeeded else { throw LAError(.authenticationFailed) }
    }
}

extension AuthenticationResult {
    /// How an `LAError` code ends an evaluation. Nothing here can produce `.authenticated`.
    /// From `LAError.h`: `userCancel` "canceled by user (e.g. tapped Cancel button)"; `systemCancel` "canceled by
    /// system (e.g. another application went to foreground)"; `appCancel` "canceled by application"; `userFallback`
    /// "the user tapped the fallback button" (under this policy the system itself falls back to the passcode, so
    /// this is a cancel); `authenticationFailed` "user failed to provide valid credentials"; `biometryLockout` "too
    /// many failed biometry attempts". The rest mean the check could not start.
    init(laErrorCode code: Int) {
        switch LAError.Code(rawValue: code) {
        case .userCancel, .systemCancel, .appCancel, .userFallback:
            self = .cancelled
        case .authenticationFailed, .biometryLockout:
            self = .failed
        case .passcodeNotSet, .biometryNotAvailable, .biometryNotEnrolled, .notInteractive, .invalidContext:
            self = .unavailable
        default:
            self = .failed
        }
    }
}

/// The notes-lock check on the real device (ADR 026 §6). It decides nothing about locking: it reports whether the
/// system confirmed the owner, and the feature's gate unlocks only on `.authenticated`.
@MainActor
public final class LiveBiometrics: Biometrics {
    private let check: any DeviceOwnerCheck

    public convenience init() {
        self.init(check: LAContextDeviceOwnerCheck())
    }

    init(check: any DeviceOwnerCheck) {
        self.check = check
    }

    public func availability() -> BiometricsAvailability {
        let preflight = check.preflight()
        guard preflight.canEvaluate else {
            // Only the documented `passcodeNotSet` hides the lock as "no passcode". Any other reason (no interaction
            // allowed, an invalid context, an error we do not know) is a setup problem, not a missing passcode.
            return preflight.errorCode == LAError.passcodeNotSet.rawValue ? .noPasscode : .unavailable
        }
        switch preflight.biometry {
        case .faceID: return .faceID
        case .touchID: return .touchID
        case .opticID: return .opticID
        case .none: return .passcodeOnly
        }
    }

    public func authenticate(reason: String) async -> AuthenticationResult {
        // LAContext.h: "localizedReason parameter is mandatory and the call will throw NSInvalidArgumentException if
        // nil or empty string is specified." Swift cannot catch that, so never call it with an empty reason.
        guard !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .unavailable }
        do {
            try await check.evaluate(reason: reason)
            return .authenticated
        } catch let error as LAError {
            return AuthenticationResult(laErrorCode: error.code.rawValue)
        } catch {
            return .failed
        }
    }
}
