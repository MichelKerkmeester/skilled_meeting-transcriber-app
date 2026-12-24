// ───────────────────────────────────────────────────────────────
// MODULE: Insights Snapshot Loader
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

// MARK: - 1. INSIGHTS FIGURES
/// One answer for the Insights page.
struct InsightsFigures: Equatable, Sendable {
    let snapshot: InsightsSnapshot
    /// True while newer figures are still being worked out behind this answer.
    let isUpdating: Bool
}

// MARK: - 2. INSIGHTS SNAPSHOT LOADER
/// Answers with the figures of the last visit at once and works out newer ones behind them. When
/// nothing changed there is one answer, and also on the very first run, once the analysis is done.
struct InsightsSnapshotLoader: Sendable {
    let databaseURL: URL

    /// Both answers carry the same `now`, so a view keyed on `generatedAt` keeps its state.
    func figures(range: InsightsRange, now: Date = Date(), calendar: Calendar = .current)
        -> AsyncThrowingStream<InsightsFigures, Error> {
        let databaseURL = databaseURL
        return AsyncThrowingStream { continuation in
            let work = Task.detached(priority: .utility) {
                do {
                    let store = DictationStore(databaseURL: databaseURL)
                    // A failed look at the saved figures is no answer yet, the full read below reports it.
                    if let saved = try? store.savedInsightsSnapshot(range: range, now: now, calendar: calendar) {
                        continuation.yield(InsightsFigures(snapshot: saved.snapshot, isUpdating: !saved.isCurrent))
                        if saved.isCurrent {
                            // The page has its right figures, so a failure here waits for the next visit.
                            try? store.completeInsightsTextHashes()
                            return continuation.finish()
                        }
                    }
                    try Task.checkCancellation()
                    let snapshot = try store.insightsSnapshot(range: range, now: now, calendar: calendar)
                    continuation.yield(InsightsFigures(snapshot: snapshot, isUpdating: false))
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in work.cancel() }
        }
    }

    /// One finished answer, for the screenshot harness.
    static func fixed(_ snapshot: InsightsSnapshot) -> AsyncThrowingStream<InsightsFigures, Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(InsightsFigures(snapshot: snapshot, isUpdating: false))
            continuation.finish()
        }
    }
}
