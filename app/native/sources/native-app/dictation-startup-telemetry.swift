// ───────────────────────────────────────────────────────────────
// MODULE: Dictation Startup Telemetry
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0

enum DictationStartupTelemetry {
    static func send(_ report: DictationStartupReport) {
        TranscriberTelemetry.signal(report.eventName, parameters: report.telemetryParameters)
        if report.outcome == .failed && report.failureReason != .none, report.failureReason != .recorderError {
            TranscriberTelemetry.errorOccurred(id: "microphone_capture_failed", category: .appState,
                message: nil, parameters: report.telemetryParameters)
        }
    }
}
