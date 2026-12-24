// ───────────────────────────────────────────────────────────────
// MODULE: Launch At Login Manager Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Launch at login")
struct LaunchAtLoginManagerTests {
    @Test("startup reconciliation reflects actual enabled status when config is off")
    func startupReconciliationReflectsActualEnabledStatus() {
        var config = AppConfig()
        config.launchAtLogin = false
        let manager = FakeLaunchAtLoginManager(registrationState: .enabled)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.reconcileOnStartup(config: config)

        #expect(result.error == nil)
        #expect(result.config.launchAtLogin)
        #expect(manager.requests.isEmpty)
    }

    @Test("a normal start asks macOS for the login item once", arguments: [
        LaunchAtLoginRegistrationState.enabled, .requiresApproval, .disabled,
    ])
    func startupAsksOnce(state: LaunchAtLoginRegistrationState) {
        var config = AppConfig()
        config.launchAtLogin = state.isRequested
        let manager = FakeLaunchAtLoginManager(registrationState: state)
        let result = LaunchAtLoginCoordinator(manager: manager).reconcileOnStartup(config: config)
        #expect(manager.statusQuestions == 1)
        #expect(result.registrationState == state)
        #expect(result.config.launchAtLogin == state.isRequested)
        #expect(manager.requests.isEmpty)
    }

    @Test("the start line names each part and rounds its time")
    func startLine() {
        let parts = [(name: "database", milliseconds: 12.4), (name: "start", milliseconds: 99.6)]
        #expect(LaunchProfiling.summary(parts, sinceLaunch: 1.2345) == "start ready after 1235 ms, database 12, start 100")
        #expect(LaunchProfiling.summary([], sinceLaunch: nil) == "start ready")
    }

    @Test("startup reconciliation applies legacy saved enabled setting")
    func startupReconciliationAppliesLegacySavedEnabledSetting() {
        var config = AppConfig()
        config.launchAtLogin = true
        let manager = FakeLaunchAtLoginManager(registrationState: .disabled)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.reconcileOnStartup(config: config)

        #expect(result.error == nil)
        #expect(result.config.launchAtLogin)
        #expect(manager.requests == [true])
    }

    @Test("setting launch at login delegates to backend and stores actual status")
    func settingLaunchAtLoginUsesBackendStatus() {
        var config = AppConfig()
        config.launchAtLogin = false
        let manager = FakeLaunchAtLoginManager(registrationState: .disabled)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.setEnabled(true, config: config)

        #expect(result.error == nil)
        #expect(result.config.launchAtLogin)
        #expect(manager.requests == [true])
    }

    @Test("failed backend update rolls config back to actual status")
    func failedBackendUpdateRollsBackConfig() {
        var config = AppConfig()
        config.launchAtLogin = true
        let manager = FakeLaunchAtLoginManager(registrationState: .disabled)
        manager.errorToThrow = TestLaunchAtLoginError.denied
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.setEnabled(true, config: config)

        #expect(result.error != nil)
        #expect(result.config.launchAtLogin == false)
        #expect(manager.requests == [true])
    }

    @Test("requires approval stays requested instead of reverting to off")
    func requiresApprovalStaysRequested() {
        var config = AppConfig()
        config.launchAtLogin = false
        let manager = FakeLaunchAtLoginManager(registrationState: .disabled)
        manager.stateAfterSuccessfulSet = .requiresApproval
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.setEnabled(true, config: config)

        #expect(result.error == nil)
        #expect(result.registrationState == .requiresApproval)
        #expect(result.config.launchAtLogin)
        #expect(manager.requests == [true])
    }

    @Test("startup reconciliation reflects pending approval as requested")
    func startupReconciliationReflectsPendingApprovalAsRequested() {
        var config = AppConfig()
        config.launchAtLogin = false
        let manager = FakeLaunchAtLoginManager(registrationState: .requiresApproval)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.reconcileOnStartup(config: config)

        #expect(result.error == nil)
        #expect(result.registrationState == .requiresApproval)
        #expect(result.config.launchAtLogin)
        #expect(manager.requests.isEmpty)
    }

    @Test("status refresh re-queries approval without re-registering")
    func statusRefreshRequeriesApprovalWithoutReregistering() {
        var config = AppConfig()
        config.launchAtLogin = true
        let manager = FakeLaunchAtLoginManager(registrationState: .enabled)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.refreshStatus(config: config)

        #expect(result.error == nil)
        #expect(result.registrationState == .enabled)
        #expect(result.config.launchAtLogin)
        #expect(manager.requests.isEmpty)
    }

    @Test("status refresh reflects external disable")
    func statusRefreshReflectsExternalDisable() {
        var config = AppConfig()
        config.launchAtLogin = true
        let manager = FakeLaunchAtLoginManager(registrationState: .disabled)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        let result = coordinator.refreshStatus(config: config)

        #expect(result.error == nil)
        #expect(result.registrationState == .disabled)
        #expect(result.config.launchAtLogin == false)
        #expect(manager.requests.isEmpty)
    }

    @Test("opening login item settings delegates to backend")
    func openLoginItemSettingsDelegatesToBackend() {
        let manager = FakeLaunchAtLoginManager(registrationState: .requiresApproval)
        let coordinator = LaunchAtLoginCoordinator(manager: manager)

        coordinator.openSystemSettingsLoginItems()

        #expect(manager.openedSettings)
    }
}

private enum TestLaunchAtLoginError: Error {
    case denied
}

private final class FakeLaunchAtLoginManager: LaunchAtLoginManaging {
    private var storedState: LaunchAtLoginRegistrationState
    private(set) var statusQuestions = 0
    var registrationState: LaunchAtLoginRegistrationState {
        get {
            statusQuestions += 1
            return storedState
        }
        set { storedState = newValue }
    }
    var requests: [Bool] = []
    var errorToThrow: Error?
    var openedSettings = false
    var stateAfterSuccessfulSet: LaunchAtLoginRegistrationState?

    init(registrationState: LaunchAtLoginRegistrationState) {
        storedState = registrationState
    }

    func setEnabled(_ enabled: Bool) throws {
        requests.append(enabled)
        if let errorToThrow {
            throw errorToThrow
        }
        registrationState = stateAfterSuccessfulSet ?? (enabled ? .enabled : .disabled)
    }

    func openSystemSettingsLoginItems() {
        openedSettings = true
    }
}
