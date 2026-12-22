// ───────────────────────────────────────────────────────────────
// MODULE: Local Telemetry
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Category of a diagnostic incident shared only with the local report flow.
enum TelemetryErrorCategory: String, Sendable {
    case appState
    case thrownException
}

/// Local-only telemetry. The fork sends no usage or diagnostic events over the
/// network. Call sites stay in place so the app keeps one shape at its seams,
/// while the local word counts in Insights come straight from the database.
enum TranscriberTelemetry {
    static func signal(_ name: String, parameters: [String: String] = [:]) {
        _ = parameters
        _ = ProductAnalytics.migratedEvent(name)
    }

    static func errorOccurred(id: String, category: TelemetryErrorCategory, message: String?, parameters: [String: String]) {
        _ = id
        _ = category
        _ = message
        _ = parameters
    }

    static func sendProductEvent(_ event: ProductAnalyticsEvent, token: String) {
        _ = event
        _ = token
    }

    // Called only by the serial utility worker after its durable checkpoint.
    // Nothing leaves the machine, so the numeric batch stays local.
    static func sendWordBatch(_ batch: DictationWordBatch, token: String) {
        _ = batch
        _ = token
    }

    @MainActor static func initialize() {}

    @MainActor static func setDisabled(_ disabled: Bool) {
        _ = disabled
    }
}
