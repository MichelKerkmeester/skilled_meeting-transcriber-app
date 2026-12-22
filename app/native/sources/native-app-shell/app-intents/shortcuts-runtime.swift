// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Shortcuts Runtime
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberApp

@available(macOS 13.0, *)
enum TranscriberShortcutsRuntime {
    /// Resolves the running controller. Shortcuts/Siri can cold-launch the
    /// app, and `TranscriberController.current` is only set once
    /// `applicationDidFinishLaunching` runs, so wait briefly instead of
    /// failing with a spurious "not running" while the app is mid-launch.
    @MainActor
    static func waitForController(timeout: TimeInterval = 5) async throws -> TranscriberController {
        let deadline = ContinuousClock.now + .seconds(timeout)
        while ContinuousClock.now < deadline {
            if let controller = TranscriberController.current { return controller }
            try Task.checkCancellation()
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard let controller = TranscriberController.current else {
            throw TranscriberShortcutsError.notRunning
        }
        return controller
    }
}
