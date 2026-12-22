// ───────────────────────────────────────────────────────────────
// MODULE: Preferences Window Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore

@MainActor
final class PreferencesWindowController: NSObject {
    private let controller: TranscriberController

    init(controller: TranscriberController) {
        self.controller = controller
    }

    func show() {
        controller.openHistoryWindow(tab: .settings)
    }

    func refresh() {
        controller.syncAppState()
    }
}
