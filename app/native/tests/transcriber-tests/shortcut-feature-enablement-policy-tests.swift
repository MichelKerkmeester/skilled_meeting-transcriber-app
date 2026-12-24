// ───────────────────────────────────────────────────────────────
// MODULE: Shortcut Feature Enablement Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
@testable import TranscriberApp

@Suite("ShortcutFeatureEnablementPolicy")
struct ShortcutFeatureEnablementPolicyTests {
    private let allShortcutPermissions = OnboardingPermissionSnapshot(
        microphone: true,
        accessibility: true,
        inputMonitoring: true,
        systemAudio: false,
        screenRecording: false
    )

    @Test("enabled shortcut is ready regardless of original onboarding use case")
    func enabledShortcutUsesCurrentPermissions() {
        #expect(ShortcutFeatureEnablementPolicy.outcome(
            hasCompletedOnboarding: true,
            isEnabled: true,
            permissions: allShortcutPermissions
        ) == .ready)
    }

    @Test("permission grants do not enable a shortcut whose toggle is off")
    func permissionsDoNotChangeFeaturePreference() {
        #expect(ShortcutFeatureEnablementPolicy.outcome(
            hasCompletedOnboarding: true,
            isEnabled: false,
            permissions: allShortcutPermissions
        ) == .disabled)
    }

    @Test("enabled shortcut waits until all interaction permissions are granted")
    func enabledShortcutWaitsForPermissions() {
        let missingAccessibility = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: true,
            systemAudio: true,
            screenRecording: true
        )

        #expect(ShortcutFeatureEnablementPolicy.outcome(
            hasCompletedOnboarding: true,
            isEnabled: true,
            permissions: missingAccessibility
        ) == .waitForPermissions)
    }

    @Test("the permission sentence names the missing grants and no others")
    func messageNamesMissingGrantsOnly() {
        var permissions = allShortcutPermissions
        #expect(ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: permissions) == nil)

        permissions.microphone = false
        #expect(ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: permissions)
                == "Allow microphone access to use this shortcut.")

        permissions.inputMonitoring = false
        #expect(ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: permissions)
                == "Allow microphone access and Input Monitoring access to use this shortcut.")

        permissions.accessibility = false
        #expect(ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: permissions)
                == ShortcutFeatureEnablementPolicy.missingPermissionsMessage)
        #expect(ShortcutFeatureEnablementPolicy.missingPermissionsMessage
                == "Allow microphone access, Accessibility access and Input Monitoring access to use this shortcut.")
    }

    @Test("a row that needs fewer grants is told of its own alone")
    func messageFollowsTheRowsGrants() {
        var permissions = allShortcutPermissions
        permissions.accessibility = false
        permissions.inputMonitoring = false
        let grants = ShortcutPermissionGate.pushToTalk(feature: "Push to Talk", profile: .voiceNote).grants
        #expect(ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: permissions, grants: grants)
                == "Allow Input Monitoring access to use this shortcut.")
    }

    @Test("a permission sentence is told apart from another message on a row")
    func messageIsRecognised() {
        var permissions = allShortcutPermissions
        permissions.accessibility = false
        let message = ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: permissions) ?? ""
        #expect(ShortcutFeatureEnablementPolicy.isMissingPermissionsMessage(message))
        #expect(!ShortcutFeatureEnablementPolicy.isMissingPermissionsMessage("Complete Quill setup before enabling it."))
    }

    @Test("shortcuts remain inactive until onboarding completes")
    func incompleteOnboardingDoesNotStartShortcuts() {
        #expect(ShortcutFeatureEnablementPolicy.outcome(
            hasCompletedOnboarding: false,
            isEnabled: true,
            permissions: allShortcutPermissions
        ) == .disabled)
    }
}
