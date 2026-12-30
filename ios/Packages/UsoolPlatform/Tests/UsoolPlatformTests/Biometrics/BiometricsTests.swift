import LocalAuthentication
import Testing
@testable import UsoolPlatform

/// A device-owner check the test scripts: what the preflight says and how the evaluation ends.
@MainActor
final class FakeDeviceOwnerCheck: DeviceOwnerCheck {
    var preflightResult: DeviceOwnerPreflight
    var evaluation: Result<Void, any Error> = .success(())
    private(set) var preflightCalls = 0
    private(set) var reasons: [String] = []

    init(preflight: DeviceOwnerPreflight) {
        preflightResult = preflight
    }

    func preflight() -> DeviceOwnerPreflight {
        preflightCalls += 1
        return preflightResult
    }

    func evaluate(reason: String) async throws {
        reasons.append(reason)
        try evaluation.get()
    }
}

@Suite("G2-21/G2-23 Biometrics (SP-9: the platform's part)")
@MainActor
struct BiometricsTests {
    func live(
        _ preflight: DeviceOwnerPreflight = .init(canEvaluate: true, biometry: .faceID, errorCode: nil)
    ) -> (LiveBiometrics, FakeDeviceOwnerCheck) {
        let check = FakeDeviceOwnerCheck(preflight: preflight)
        return (LiveBiometrics(check: check), check)
    }

    @Test("The live policy is deviceOwnerAuthentication: biometrics first, the device passcode as fallback")
    func policy() {
        #expect(LAContextDeviceOwnerCheck.policy == .deviceOwnerAuthentication)
    }

    @Test("Availability names what the system offers first")
    func availabilityKinds() {
        let cases: [(DeviceOwnerPreflight.Biometry, BiometricsAvailability)] = [
            (.faceID, .faceID), (.touchID, .touchID), (.opticID, .opticID), (.none, .passcodeOnly),
        ]
        for (biometry, expected) in cases {
            let (biometrics, _) = live(.init(canEvaluate: true, biometry: biometry, errorCode: nil))
            #expect(biometrics.availability() == expected)
        }
    }

    @Test("No passcode set: the notes lock is not offered")
    func noPasscode() {
        let preflight = DeviceOwnerPreflight(
            canEvaluate: false, biometry: .none, errorCode: LAError.passcodeNotSet.rawValue
        )
        let (biometrics, _) = live(preflight)
        #expect(biometrics.availability() == .noPasscode)
    }

    @Test("A setup error is not 'no passcode': it is its own case, so the lock is not hidden for the wrong reason")
    func otherPreflightFailure() {
        for code in [LAError.notInteractive.rawValue, LAError.invalidContext.rawValue, 99_999] {
            let preflight = DeviceOwnerPreflight(canEvaluate: false, biometry: .none, errorCode: code)
            let (biometrics, _) = live(preflight)
            #expect(biometrics.availability() == .unavailable, "code \(code)")
        }
        let (unknown, _) = live(.init(canEvaluate: false, biometry: .none, errorCode: nil))
        #expect(unknown.availability() == .unavailable)
    }

    @Test("An empty reason never reaches LAContext, which would raise an uncatchable exception")
    func emptyReason() async {
        for reason in ["", "   ", "\n"] {
            let (biometrics, check) = live()
            #expect(await biometrics.authenticate(reason: reason) == .unavailable)
            #expect(check.reasons.isEmpty, "evaluate must not be called")
        }
    }

    @Test("Availability is asked every time, never stored")
    func notCached() {
        let (biometrics, check) = live()
        _ = biometrics.availability()
        check.preflightResult = .init(canEvaluate: false, biometry: .none, errorCode: LAError.passcodeNotSet.rawValue)
        #expect(biometrics.availability() == .noPasscode)
        #expect(check.preflightCalls == 2)
    }

    @Test("SP-9: a successful evaluation is the only way to .authenticated, and the reason reaches the system")
    func successOnly() async {
        let (biometrics, check) = live()
        let result = await biometrics.authenticate(reason: "Unlock your private notes.")
        #expect(result == .authenticated)
        #expect(check.reasons == ["Unlock your private notes."])
    }

    @Test("SP-9: cancelling leaves it locked, whether the user, the system or the app cancelled")
    func cancellation() async {
        for code in [LAError.Code.userCancel, .systemCancel, .appCancel, .userFallback] {
            let (biometrics, check) = live()
            check.evaluation = .failure(LAError(code))
            #expect(await biometrics.authenticate(reason: "r") == .cancelled, "\(code)")
        }
    }

    @Test("SP-9: a failed attempt is .failed, and setup problems are .unavailable; neither unlocks")
    func failuresAndUnavailable() async {
        let failed: [LAError.Code] = [.authenticationFailed, .biometryLockout]
        for code in failed {
            let (biometrics, check) = live()
            check.evaluation = .failure(LAError(code))
            #expect(await biometrics.authenticate(reason: "r") == .failed, "\(code)")
        }
        let unavailable: [LAError.Code] = [
            .passcodeNotSet, .biometryNotAvailable, .biometryNotEnrolled, .notInteractive, .invalidContext,
        ]
        for code in unavailable {
            let (biometrics, check) = live()
            check.evaluation = .failure(LAError(code))
            #expect(await biometrics.authenticate(reason: "r") == .unavailable, "\(code)")
        }
    }

    @Test("SP-9: no error code at all, known or not, can map to .authenticated")
    func noErrorUnlocks() async {
        for raw in -1100...1100 {
            #expect(AuthenticationResult(laErrorCode: raw) != .authenticated, "\(raw)")
        }
        let (biometrics, check) = live()
        struct Stranger: Error {}
        check.evaluation = .failure(Stranger())
        #expect(await biometrics.authenticate(reason: "r") == .failed)
    }

    @Test("Scripted biometrics: answers in order, remembers each reason, and defaults to locked")
    func scripted() async {
        let scripted = ScriptedBiometrics(availability: .faceID, results: [.cancelled, .authenticated])
        #expect(scripted.availability() == .faceID)
        #expect(await scripted.authenticate(reason: "a") == .cancelled)
        #expect(await scripted.authenticate(reason: "b") == .authenticated)
        #expect(await scripted.authenticate(reason: "c") == .failed, "an empty script never unlocks")
        #expect(scripted.reasons == ["a", "b", "c"])
    }
}
