// ───────────────────────────────────────────────────────────────
// MODULE: Push To Talk Enablement Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

struct PushToTalkEnablementIntentStore {
    private let defaults: UserDefaults
    private let key: String

    init(
        defaults: UserDefaults = .standard,
        key: String = "pushToTalk.pendingEnable"
    ) {
        self.defaults = defaults
        self.key = key
    }

    var isPending: Bool {
        defaults.bool(forKey: key)
    }

    func markPending() {
        defaults.set(true, forKey: key)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}

enum PushToTalkEnablementPolicy {
    enum PermissionProfile: String, Equatable {
        case voiceNote = "voice_note"
        case paste = "paste"

        static func resolved(for useCase: OnboardingUseCase) -> Self {
            useCase.includesVoiceNotes && !useCase.includesDictation
                ? .voiceNote
                : .paste
        }

        func hasRequiredPermissions(_ permissions: OnboardingPermissionSnapshot) -> Bool {
            switch self {
            case .voiceNote:
                OnboardingPermissionGate.hasRequiredVoiceNotesPermissions(permissions)
            case .paste:
                OnboardingPermissionGate.hasRequiredDictationPermissions(permissions)
            }
        }

        var requiresAccessibility: Bool {
            self == .paste
        }

        private static let messageStart = "Grant "
        private static let messageEnd = " to use Push to Talk."

        /// The sentence for the grants that are missing and no others, so it agrees with the word a
        /// blocked row reads. Without a snapshot it names every grant this profile needs.
        func missingPermissionsMessage(for permissions: OnboardingPermissionSnapshot?) -> String {
            var needed: [(name: String, isHeld: Bool)] = [("Microphone", permissions?.microphone ?? false)]
            if requiresAccessibility { needed.append(("Accessibility", permissions?.accessibility ?? false)) }
            needed.append(("Input Monitoring", permissions?.inputMonitoring ?? false))
            let missing = needed.filter { !$0.isHeld }.map(\.name)
            let names = missing.isEmpty ? needed.map(\.name) : missing
            let list = names.count > 1
                ? names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
                : names[0]
            return Self.messageStart + list + Self.messageEnd
        }

        /// Whether a message is one of these sentences, so a later grant can replace or clear it.
        static func isMissingPermissionsMessage(_ message: String) -> Bool {
            message.hasPrefix(messageStart) && message.hasSuffix(messageEnd)
        }
    }

    enum Outcome: Equatable {
        case disabled
        case ready
        case waitForPermissions
    }

    static func shouldStartDictationHotkeyMonitor(
        hasCompletedOnboarding: Bool,
        hasRequiredPermissions: Bool,
        isEnabled: Bool
    ) -> Bool {
        hasCompletedOnboarding && hasRequiredPermissions && isEnabled
    }

    static func shouldReconcilePendingEnable(
        hasCompletedOnboarding: Bool,
        isPending: Bool
    ) -> Bool {
        hasCompletedOnboarding && isPending
    }

    static func outcome(
        isEnabled: Bool,
        hasRequiredPermissions: Bool
    ) -> Outcome {
        guard isEnabled else { return .disabled }
        return hasRequiredPermissions ? .ready : .waitForPermissions
    }
}
