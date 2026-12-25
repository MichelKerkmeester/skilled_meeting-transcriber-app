// ───────────────────────────────────────────────────────────────
// MODULE: Folder External Change Relay
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// Reads folders, meetings and the saved order after a command line write. The order comes
/// from disk into memory without a settings save, so the app cannot write its old order back.
@MainActor
enum FolderExternalChangeRelay {
    typealias Refresh = @MainActor (TranscriberController) -> Void

    @discardableResult
    static func reload(
        configURL: URL,
        into controller: TranscriberController,
        force: Bool = false,
        refresh: Refresh = { $0.refreshLibrary() }
    ) -> Bool {
        // Settings that cannot be read keep the order in memory. The folders themselves still changed.
        let order = FolderOrderConfigFile.readBack(configURL)
        let changed = order.map { $0 != controller.config.folderOrder } ?? false
        guard changed || force else { return false }
        if changed, let order { controller.adoptStoredFolderOrder(order) }
        controller.reconcileExternalFolderReferences()
        refresh(controller)
        return true
    }
}
