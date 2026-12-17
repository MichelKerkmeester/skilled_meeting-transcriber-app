// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard ICloud Sync Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The iCloud sync command as a list screen's action panel offers it: Sync with iCloud when sync
/// is on, Retry after an error, Set up iCloud sync when it is off, and a disabled Syncing line
/// while a sync runs. The search bars hold only the field and its scope chip, so this is where
/// the command lives.
enum DashboardICloudSyncAction {
    static func title(isEnabled: Bool, isSyncing: Bool, hasError: Bool) -> String {
        if isSyncing { return "Syncing with iCloud…" }
        if hasError { return "Retry iCloud sync" }
        return isEnabled ? "Sync with iCloud" : "Set up iCloud sync…"
    }

    static func make(
        isEnabled: Bool,
        isSyncing: Bool,
        hasError: Bool,
        onSync: @escaping () -> Void,
        onSetUp: @escaping () -> Void
    ) -> MuesliAction {
        MuesliAction(
            id: "icloud-sync",
            title: title(isEnabled: isEnabled, isSyncing: isSyncing, hasError: hasError),
            symbol: hasError ? "icloud.slash" : "icloud",
            isEnabled: !isSyncing,
            perform: isEnabled ? onSync : onSetUp
        )
    }

    @MainActor
    static func make(appState: AppState, controller: MuesliController) -> MuesliAction {
        make(
            isEnabled: appState.config.iCloudSyncEnabled,
            isSyncing: appState.isICloudSyncInProgress,
            hasError: appState.iCloudBridgeState == .error,
            onSync: { controller.performICloudSync() },
            onSetUp: {
                controller.openSettings(.pane(.general), anchor: SettingsSearchIndex.anchor("iCloud sync"))
            }
        )
    }
}

/// Spins while syncing. Under Reduce Motion it stays still; the button's label and
/// disabled state still report that a sync is in progress.
struct RotatingSyncIcon: View {
    let systemName: String
    let isAnimating: Bool
    let font: Font
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotationDegrees = 0.0

    var body: some View {
        Image(systemName: systemName)
            .font(font)
            .symbolRenderingMode(.hierarchical)
            .rotationEffect(.degrees(rotationDegrees))
            .onAppear { updateRotation(animated: false) }
            .onChange(of: isAnimating) { _, _ in updateRotation(animated: true) }
            .onChange(of: reduceMotion) { _, _ in updateRotation(animated: false) }
    }

    private func updateRotation(animated: Bool) {
        guard isAnimating, !reduceMotion else {
            if animated && !reduceMotion {
                withAnimation(.easeOut(duration: 0.15)) { rotationDegrees = 0 }
            } else {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) { rotationDegrees = 0 }
            }
            return
        }

        rotationDegrees = 0
        withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
            rotationDegrees = 360
        }
    }
}
