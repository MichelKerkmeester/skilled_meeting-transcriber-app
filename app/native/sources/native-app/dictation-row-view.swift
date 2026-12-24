// ───────────────────────────────────────────────────────────────
// MODULE: Dictation Row View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A dictation is one line of the activity feed and the Dictations list; this is what shows under that
// line: the whole text and the steps of a computer-use run.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. DICTATION DETAILS
enum DictationDetailLogic {
    static func displayFinalStatus(_ status: String) -> String {
        switch status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "running": return "Running"
        case "interrupted": return "Interrupted"
        case "done": return "Done"
        case "timed_out", "timedout": return "Timed out"
        case "failed", "fail": return "Failed"
        case "confirm", "needsconfirmation", "needs_confirmation": return "Confirm"
        case "cancelled", "canceled": return "Cancelled"
        default: return status.capitalized
        }
    }

    static func statusColor(_ status: String) -> Color {
        switch status.lowercased() {
        case "done", "executed": return TranscriberTheme.successText
        case "confirm", "needsconfirmation", "timed_out", "timedout": return TranscriberTheme.warningText
        case "failed", "unsupported": return TranscriberTheme.destructiveText
        default: return TranscriberTheme.textTertiary
        }
    }
}

/// A dictation in full, and the steps of its computer-use run when it has one.
struct DictationDetailView: View {
    let record: DictationRecord

    private var isQuill: Bool { record.source == "quil" }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Text(record.rawText)
                .font(TranscriberTheme.reading())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineSpacing(rem(DictationDetailMetrics.readingLineSpacing))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let trace = record.computerUseTrace {
                Divider().opacity(TranscriberTheme.opacityMedium)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    ForEach(trace.events) { event in
                        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                            HStack(spacing: TranscriberTheme.spacing8) {
                                if !isQuill {
                                    Text(event.step.map { "Step \($0)" } ?? "Run")
                                        .font(TranscriberTheme.metadata())
                                        .monospacedDigit()
                                        .foregroundStyle(TranscriberTheme.textTertiary)
                                        .frame(width: rem(DictationDetailMetrics.stepColumnWidth), alignment: .leading)
                                }
                                Text(event.title)
                                    .font(TranscriberTheme.captionMedium())
                                    .foregroundStyle(TranscriberTheme.textSecondary)
                                if let status = ComputerUseTraceFormatter.displayStatus(for: event) {
                                    Text(status)
                                        .font(TranscriberTheme.metadata())
                                        .foregroundStyle(DictationDetailLogic.statusColor(status))
                                }
                            }
                            Text(event.body)
                                .font(["model_output", "quil_model"].contains(event.kind)
                                      ? TranscriberTheme.font(size: DictationDetailMetrics.monoSize, design: .monospaced)
                                      : TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                // A step's text starts past the step column.
                                .padding(.leading, isQuill ? 0 : rem(DictationDetailMetrics.stepColumnWidth)
                                         + TranscriberTheme.spacing8)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 3. DICTATION DETAIL METRICS
/// Unzoomed lengths of the open row. The theme applies the window zoom when it reads one.
private enum DictationDetailMetrics {
    static let readingLineSpacing: CGFloat = 3
    static let stepColumnWidth: CGFloat = 48
    static let monoSize: CGFloat = 12
}
