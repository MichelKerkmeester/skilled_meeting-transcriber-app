// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Pending View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Purpose: The Notes and Transcript tabs of a meeting that is still being
// processed, and the calm waiting state its Transcript tab shows.

// MARK: - 1. IMPORTS
import TranscriberCore
import SwiftUI

// MARK: - 2. DOCUMENT TABS POLICY
/// Which meetings carry the Notes and Transcript tabs. A finished meeting has both documents. A
/// meeting being processed gets the same tabs, so the page keeps its shape when the transcript
/// arrives and the tab fills in place. A live meeting has its own Notes and Live switch, and a
/// note or a failed meeting has only the notes.
enum MeetingDocumentTabsPolicy {
    static func showsTabs(status: MeetingStatus) -> Bool {
        status == .completed || status == .processing
    }
}

// MARK: - 3. TRANSCRIPT PANE STATE
/// What the Transcript tab shows: the transcript, or a waiting state while it is being written.
/// The waiting state names only what the app knows. Processing exposes no stage or share of the
/// work to the page, so it says the transcript is being written; a re-transcription reports its
/// own step and share, and those are shown as they are.
enum TranscriptPaneState: Equatable {
    case transcript
    case pending(title: String, detail: String, fraction: Double?)

    static let pendingTitle = "Transcribing\u{2026}"
    static let processingDetail = "\(AppIdentity.displayName) is writing the transcript from the recording. It appears here when processing finishes."

    static func resolve(status: MeetingStatus, retranscription: MeetingRetranscriptionProgress?) -> TranscriptPaneState {
        guard status == .processing else { return .transcript }
        if let job = retranscription, job.isRunning {
            let fraction = job.fraction > 0 ? min(job.fraction, 1) : nil
            let percent = fraction.map { " \(Int(($0 * 100).rounded())) percent done." } ?? ""
            return .pending(title: pendingTitle, detail: job.message + percent, fraction: fraction)
        }
        return .pending(title: pendingTitle, detail: processingDetail, fraction: nil)
    }
}

// MARK: - 4. TRANSCRIPT PENDING VIEW
/// The Transcript tab of a meeting being processed: a small spinner, or a bar when the share of
/// the work is known, over the shared empty state. No placeholder lines stand in for words that
/// do not exist yet.
struct TranscriptPendingView: View {
    let title: String
    let detail: String
    let fraction: Double?

    var body: some View {
        TranscriberEmptyState(symbol: "waveform", title: title, detail: detail) {
            Group {
                if let fraction {
                    ProgressView(value: fraction)
                        .progressViewStyle(.linear)
                        .frame(width: rem(160))
                        .accessibilityLabel("Transcription progress")
                } else {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel("Transcribing")
                }
            }
            .tint(TranscriberTheme.textSecondary)
            .padding(.top, TranscriberTheme.spacing4)
        }
        .padding(.top, TranscriptPendingViewMetrics.emptyStateTopInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityIdentifier("meeting.transcript.pending")
    }
}

// MARK: - TRANSCRIPT PENDING VIEW METRICS
/// Top inset for the transcript pending view. The theme applies the window zoom when it reads
/// a length.
private enum TranscriptPendingViewMetrics {
    static var emptyStateTopInset: CGFloat { rem(64) }
}
