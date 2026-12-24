// ───────────────────────────────────────────────────────────────
// MODULE: Launch At Login Manager
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import ServiceManagement
import TranscriberCore

enum LaunchAtLoginRegistrationState: Equatable {
    case disabled
    case enabled
    case requiresApproval

    var isRequested: Bool {
        switch self {
        case .disabled:
            return false
        case .enabled, .requiresApproval:
            return true
        }
    }
}

protocol LaunchAtLoginManaging {
    var registrationState: LaunchAtLoginRegistrationState { get }
    func setEnabled(_ enabled: Bool) throws
    func openSystemSettingsLoginItems()
}

struct LaunchAtLoginUpdateResult {
    let config: AppConfig
    let registrationState: LaunchAtLoginRegistrationState
    let error: Error?
}

struct LaunchAtLoginCoordinator {
    let manager: LaunchAtLoginManaging

    func reconcileOnStartup(config: AppConfig) -> LaunchAtLoginUpdateResult {
        // One question to macOS serves both the check and the answer, because each one takes long.
        let state = manager.registrationState
        if config.launchAtLogin, !state.isRequested {
            return setEnabled(true, config: config)
        }

        return result(config: config, state: state)
    }

    func refreshStatus(config: AppConfig) -> LaunchAtLoginUpdateResult {
        result(config: config, state: manager.registrationState)
    }

    private func result(config: AppConfig, state: LaunchAtLoginRegistrationState) -> LaunchAtLoginUpdateResult {
        var updated = config
        updated.launchAtLogin = state.isRequested
        return LaunchAtLoginUpdateResult(config: updated, registrationState: state, error: nil)
    }

    func setEnabled(_ enabled: Bool, config: AppConfig) -> LaunchAtLoginUpdateResult {
        var updated = config
        do {
            try manager.setEnabled(enabled)
            let state = manager.registrationState
            updated.launchAtLogin = state.isRequested
            return LaunchAtLoginUpdateResult(config: updated, registrationState: state, error: nil)
        } catch {
            let state = manager.registrationState
            updated.launchAtLogin = state.isRequested
            return LaunchAtLoginUpdateResult(config: updated, registrationState: state, error: error)
        }
    }

    func openSystemSettingsLoginItems() {
        manager.openSystemSettingsLoginItems()
    }
}

final class SystemLaunchAtLoginManager: LaunchAtLoginManaging {
    var registrationState: LaunchAtLoginRegistrationState {
        // The login items belong to the installed app, never to a test host or a loose build.
        guard TranscriberPaths.isPackagedProcess else { return .disabled }
        switch SMAppService.mainApp.status {
        case .enabled:
            return .enabled
        case .requiresApproval:
            return .requiresApproval
        case .notRegistered, .notFound:
            return .disabled
        @unknown default:
            return .disabled
        }
    }

    func setEnabled(_ enabled: Bool) throws {
        guard TranscriberPaths.isPackagedProcess else { return }
        let service = SMAppService.mainApp
        switch (enabled, registrationState) {
        case (true, .enabled), (true, .requiresApproval), (false, .disabled):
            return
        case (true, _):
            try service.register()
        case (false, _):
            try service.unregister()
        }
    }

    func openSystemSettingsLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
