// ───────────────────────────────────────────────────────────────
// MODULE: Private Content Task
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

@MainActor
func privateContentTask<T: Sendable>(session: ContentPrivacy.Session,
    operation: @escaping @MainActor @Sendable () async -> T) -> Task<T, Never> {
    Task { await ContentPrivacy.$session.withValue(session) { await operation() } }
}
