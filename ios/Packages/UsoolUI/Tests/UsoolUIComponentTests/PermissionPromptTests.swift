import Foundation
import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PermissionPrompt")
struct PermissionPromptTests {
    private typealias Samples = PreviewSamples

    /// One prompt per kind, with the approved copy (Content Spec 7.5).
    private struct Case {
        let kind: PermissionPrompt.Kind
        let title: String
        let message: String
        let continueTitle: String
        let notNowTitle: String
    }

    private static let cases = [
        Case(
            kind: .location, title: Samples.permissionsLocationTitle, message: Samples.permissionsLocationBody,
            continueTitle: Samples.permissionsLocationAllow, notNowTitle: Samples.permissionsLocationCity
        ),
        Case(
            kind: .notifications, title: Samples.permissionsNotificationsTitle,
            message: Samples.permissionsNotificationsBody, continueTitle: Samples.permissionsNotificationsAllow,
            notNowTitle: Samples.permissionsNotificationsLater
        ),
    ]

    private func prompt(
        _ item: Case, continueEnabled: Bool = true, notNowEnabled: Bool = true,
        onContinue: @escaping () -> Void = {}, onNotNow: @escaping () -> Void = {}
    ) -> PermissionPrompt {
        PermissionPrompt(
            kind: item.kind, title: Samples.resource(item.title), message: Samples.resource(item.message),
            continueAction: StateAction(
                title: Samples.resource(item.continueTitle), isEnabled: continueEnabled, perform: onContinue
            ),
            notNowAction: StateAction(
                title: Samples.resource(item.notNowTitle), isEnabled: notNowEnabled, perform: onNotNow
            )
        )
    }

    private func face(_ item: Case, pressedContinue: Bool = false, pressedNotNow: Bool = false, enabled: Bool = true)
        -> some View {
        PermissionPromptFace(
            kind: item.kind, title: Samples.resource(item.title), message: Samples.resource(item.message),
            continueTitle: Samples.resource(item.continueTitle), notNowTitle: Samples.resource(item.notNowTitle),
            isContinuePressed: pressedContinue, isNotNowPressed: pressedNotNow, isEnabled: enabled
        )
    }

    private func variants(_ item: Case) -> some View {
        face(item).padding(20)
    }

    // Snapshots

    @Test func locationAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: variants(Self.cases[0]), name: "permissionprompt_location", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func notificationsAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: variants(Self.cases[1]), name: "permissionprompt_notifications", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func everyKindHoldsAtAX5OnBothWidths() {
        assertSnapshot(
            of: variants(Self.cases[0]), name: "permissionprompt_location", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: variants(Self.cases[1]), name: "permissionprompt_notifications", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressedAndDisabledActionsAtDefaultAndAX3OnBothWidths() {
        // One prompt per image: three stacked at AX3 on 375 pt is taller than ImageRenderer can write.
        assertSnapshot(
            of: face(Self.cases[0], pressedContinue: true).padding(20), name: "permissionprompt_continue_pressed",
            devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face(Self.cases[1], pressedNotNow: true).padding(20), name: "permissionprompt_notnow_pressed",
            devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: face(Self.cases[0], enabled: false).padding(20), name: "permissionprompt_disabled",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func theRealViewDrawsWithBothActions() {
        assertSnapshot(
            of: prompt(Self.cases[0]).padding(20), name: "permissionprompt_real", devices: [.iPhone17, .iPhoneSE]
        )
    }

    // No word breaks in the middle

    @Test func noWordBreaksInTheMiddleAtAX5OnTheNarrowWidth() {
        // The rendered face, as the snapshot draws it (20 pt around it), with one slot holding the word under test.
        func slot(_ item: Case, title: String? = nil, message: String? = nil, cont: String? = nil, later: String? = nil)
            -> some View {
            PermissionPromptFace(
                kind: item.kind, title: Samples.resource(title ?? "x"), message: Samples.resource(message ?? "x"),
                continueTitle: Samples.resource(cont ?? "x"), notNowTitle: Samples.resource(later ?? "x"),
                isContinuePressed: false, isNotNowPressed: false, isEnabled: true
            )
            .padding(20)
        }
        for item in Self.cases {
            #expect(WordFit.wordsThatBreak(in: item.title) { slot(item, title: $0) }.isEmpty, "title")
            #expect(WordFit.wordsThatBreak(in: item.message) { slot(item, message: $0) }.isEmpty, "message")
            #expect(WordFit.wordsThatBreak(in: item.continueTitle) { slot(item, cont: $0) }.isEmpty, "continue")
            #expect(WordFit.wordsThatBreak(in: item.notNowTitle) { slot(item, later: $0) }.isEmpty, "not now")
        }
    }

    // Behaviour: the prompt reports the choice and requests nothing itself

    @Test func eachActionRunsItsOwnClosure() {
        var events: [String] = []
        let view = prompt(
            Self.cases[1], onContinue: { events.append("continue") }, onNotNow: { events.append("notNow") }
        )
        view.triggerContinue()
        #expect(events == ["continue"])
        view.triggerNotNow()
        #expect(events == ["continue", "notNow"])
    }

    @Test func disabledActionsBlockTheirClosures() {
        var taps = 0
        let view = prompt(
            Self.cases[0], continueEnabled: false, notNowEnabled: false, onContinue: { taps += 1 },
            onNotNow: { taps += 1 }
        )
        view.triggerContinue()
        view.triggerNotNow()
        #expect(taps == 0)
    }

    @Test func thereAreTwoKindsAndNeitherACompassNorAFaceIDPrompt() {
        // Content Spec 7.5: the compass on iOS needs no permission. Onboarding plan 2.2: Face ID is asked only by
        // the system, when the Settings toggle is switched on, with no in-app pre-prompt.
        #expect(PermissionPrompt.Kind.allCases == [.location, .notifications])
    }

    // Accessibility

    @Test func theTitleIsAHeaderAndTheIconIsDecorative() {
        for item in Self.cases {
            let probe = ViewProbe(prompt(item))
            #expect(probe.hasHeader(containing: item.title), "\(item.kind) title should carry the header trait")
            #expect(probe.everyImageIsHidden, "\(item.kind) icon should be hidden from VoiceOver")
        }
    }

    @Test func eachKindHasItsOwnIcon() {
        let symbols = PermissionPrompt.Kind.allCases.map(\.symbol)
        #expect(Set(symbols).count == symbols.count)
    }

    @Test func bothActionsAreButtonsAndTheDisabledStateReachesThem() {
        let item = Self.cases[0]
        let probe = ViewProbe(prompt(item))
        #expect(probe.button(titled: item.continueTitle)?.isDisabled == false)
        #expect(probe.button(titled: item.notNowTitle)?.isDisabled == false)
        let disabled = ViewProbe(prompt(item, continueEnabled: false, notNowEnabled: true))
        #expect(disabled.button(titled: item.continueTitle)?.isDisabled == true)
        #expect(disabled.button(titled: item.notNowTitle)?.isDisabled == false)
    }

    @Test func theBodyIsReadAsText() {
        for item in Self.cases {
            #expect(ViewProbe(prompt(item)).texts.contains(item.message))
        }
    }

    @Test func actionsAreAtLeast44PointsTallAndEightPointsApart() {
        let item = Self.cases[0]
        for variant in [PermissionPrompt.continueVariant, PermissionPrompt.notNowVariant] {
            let height = HostedSize.size(
                of: StateActionButton(
                    action: StateAction(title: Samples.resource(item.notNowTitle), perform: {}), variant: variant
                ),
                width: 300
            ).height
            #expect(height >= 44, "\(variant) is \(height) pt tall")
        }
        #expect(PermissionPromptMetrics.actionSpacing >= 8)
    }

    @Test func textMeetsContrastOnTheCanvas() {
        #expect(Contrast.ratio(EmptyStateMetrics.titleColor, UsoolColor.Surface.canvas) >= 4.5)
        #expect(Contrast.ratio(EmptyStateMetrics.messageColor, UsoolColor.Surface.canvas) >= 4.5)
        let primary = PermissionPrompt.continueVariant
        #expect(Contrast.ratio(primary.foreground, primary.fill ?? UsoolColor.Surface.canvas) >= 4.5)
        let secondary = PermissionPrompt.notNowVariant
        #expect(Contrast.ratio(secondary.foreground, secondary.fill ?? UsoolColor.Surface.canvas) >= 4.5)
    }

    @Test func pressedDimsTo082() {
        #expect(UsoolPressFade.opacity(isPressed: true, isEnabled: true) == 0.82)
    }
}
