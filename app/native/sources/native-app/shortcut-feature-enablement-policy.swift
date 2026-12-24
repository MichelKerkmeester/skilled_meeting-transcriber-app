// ───────────────────────────────────────────────────────────────
// MODULE: Shortcut Feature Enablement Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Runtime availability for shortcuts that record speech and then act on text in
/// another app. Onboarding intent chooses initial defaults, but must not remain a
/// permanent eligibility gate after setup.
enum ShortcutFeatureEnablementPolicy {
    enum Outcome: Equatable {
        case disabled
        case waitForPermissions
        case ready
    }

    private static let messageStart = "Allow "
    private static let messageEnd = " to use this shortcut."

    /// The sentence for a caller that has no permission snapshot, naming every grant.
    static let missingPermissionsMessage = message(naming: ShortcutPermissionGate.standardGrants)

    /// The sentence for the grants that are missing and no others, so it agrees with the word a
    /// blocked row reads. A row that needs fewer grants passes its own. Nil when nothing is missing.
    static func missingPermissionsMessage(
        for permissions: OnboardingPermissionSnapshot,
        grants: [ShortcutPermissionGate.Grant] = ShortcutPermissionGate.standardGrants
    ) -> String? {
        let missing = grants.filter { !$0.isHeld(in: permissions) }
        return missing.isEmpty ? nil : message(naming: missing)
    }

    /// Whether a message is one of these sentences, so a later grant can replace or clear it.
    static func isMissingPermissionsMessage(_ message: String) -> Bool {
        message.hasPrefix(messageStart) && message.hasSuffix(messageEnd)
    }

    private static func message(naming grants: [ShortcutPermissionGate.Grant]) -> String {
        let names = grants.map(\.permissionName)
        let list = names.count > 1
            ? names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
            : names.first ?? ""
        return messageStart + list + messageEnd
    }

    static func hasRequiredPermissions(_ permissions: OnboardingPermissionSnapshot) -> Bool {
        OnboardingPermissionGate.hasRequiredDictationPermissions(permissions)
    }

    static func outcome(
        hasCompletedOnboarding: Bool,
        isEnabled: Bool,
        permissions: OnboardingPermissionSnapshot
    ) -> Outcome {
        guard hasCompletedOnboarding, isEnabled else { return .disabled }
        return hasRequiredPermissions(permissions) ? .ready : .waitForPermissions
    }
}

/// The permission gate that governs enabling one shortcut setting: the feature name used in
/// the missing-grant copy, the grants in request order and the short availability word. The
/// setting definition, the settings control and the Shortcuts row all read this one rule.
struct ShortcutPermissionGate: Equatable {
    enum Grant: String, CaseIterable {
        case microphone
        case accessibility
        case inputMonitoring

        /// The grant as a sentence names it after "Allow".
        var permissionName: String {
            switch self {
            case .microphone: return "microphone access"
            case .accessibility: return "Accessibility access"
            case .inputMonitoring: return "Input Monitoring access"
            }
        }

        func isHeld(in permissions: OnboardingPermissionSnapshot) -> Bool {
            switch self {
            case .microphone: return permissions.microphone
            case .accessibility: return permissions.accessibility
            case .inputMonitoring: return permissions.inputMonitoring
            }
        }

        /// The word a blocked Shortcuts row reads for this grant.
        var availabilityWord: String {
            switch self {
            case .microphone: return "Mic access needed"
            case .accessibility: return "Accessibility access needed"
            case .inputMonitoring: return "Input Monitoring access needed"
            }
        }

        /// The sentence a blocked setting or search hit reads, naming the grant first.
        func reason(feature: String, purpose: String?) -> String {
            let suffix = purpose.map { " \($0)" } ?? ""
            return "Allow \(permissionName) to use \(feature)\(suffix)."
        }
    }

    let feature: String
    let purpose: String?
    let grants: [Grant]

    static let standardGrants: [Grant] = [.microphone, .accessibility, .inputMonitoring]

    static func standard(feature: String, purpose: String? = nil) -> Self {
        Self(feature: feature, purpose: purpose, grants: standardGrants)
    }

    static func pushToTalk(feature: String, profile: PushToTalkEnablementPolicy.PermissionProfile) -> Self {
        Self(feature: feature, purpose: nil,
             grants: profile.requiresAccessibility ? standardGrants : [.microphone, .inputMonitoring])
    }

    func firstMissingGrant(in permissions: OnboardingPermissionSnapshot) -> Grant? {
        grants.first { !$0.isHeld(in: permissions) }
    }

    /// The short word for a blocked row, or nil when every required grant is held.
    func availabilityWord(in permissions: OnboardingPermissionSnapshot) -> String? {
        firstMissingGrant(in: permissions)?.availabilityWord
    }

    /// The unavailable reason for a choice value, or nil when the choice is not the enabling
    /// value or every required grant is held.
    func reason(for value: String, enabledValue: String = "on",
                in permissions: OnboardingPermissionSnapshot) -> String? {
        guard value == enabledValue, let grant = firstMissingGrant(in: permissions) else { return nil }
        return grant.reason(feature: feature, purpose: purpose)
    }
}
