// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Shortcuts Store
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import TranscriberCore
import TranscriberApp

/// Shared DB access for read-only App Intents. Opens its own connection
/// rather than routing through TranscriberController.current, so "get last
/// dictation/meeting" Shortcuts still work even when Skilled Transcriber isn't running.
/// Uses AppIdentity.supportDirectoryURL (reads the running process's own
/// Bundle.main) rather than the TranscriberPaths default, so this resolves the
/// correct per-identity database (TranscriberDev, Skilled Transcriber or
/// TranscriberCanary) instead of always reading production data regardless of
/// which app is actually running.
enum TranscriberShortcutsStore {
    static func open() throws -> DictationStore {
        // The app settles an earlier library at launch. Until then the default one must not be made here.
        guard !IdentityLaunch.isWaitingForLibrary else { throw TranscriberShortcutsError.notRunning }
        let store = DictationStore(
            databaseURL: AppIdentity.supportDirectoryURL.appendingPathComponent("transcriber.db")
        )
        try store.migrateIfNeeded()
        return store
    }
}
