// ───────────────────────────────────────────────────────────────
// MODULE: Failed Dictations View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

struct FailedDictationsView: View {
    let appState: AppState
    let controller: TranscriberController
    @State private var expandedID: UUID?
    @State private var pendingDiscard: FailedDictation?
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        if !appState.failedDictations.isEmpty {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                Text("Recordings to recover")
                    .font(TranscriberTheme.callout())
                Text("Failed recordings stay on this Mac until recovered or discarded. Retry uses your selected local model and saves text to history.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                ScrollView {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        ForEach(appState.failedDictations) { record in
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                                HStack {
                                    Button {
                                        expandedID = expandedID == record.id ? nil : record.id
                                    } label: {
                                        Label { Text(record.startedAt.formatted(date: .abbreviated, time: .shortened)) } icon: { TranscriberIcon((expandedID == record.id) ? .caretDown : .caretRight, size: TranscriberTheme.glyphMedium) }
                                    }
                                    .buttonStyle(.plain)
                                    Spacer()
                                    if appState.recoveringDictationID == record.id {
                                        ProgressView().controlSize(TranscriberTheme.controlSize(.small))
                                        Button("Cancel") { controller.cancelDictationRecovery() }
                                    } else {
                                        Button("Retry locally") { controller.retryFailedDictation(record) }
                                            .disabled(appState.recoveringDictationID != nil || appState.dictationState != .idle
                                                      || appState.activeAudioImportCount > 0 || appState.modelFileMutationCount > 0
                                                      || appState.isMeetingRecording || appState.isMeetingStarting)
                                        Button("Discard", role: .destructive) { pendingDiscard = record }
                                            .disabled(appState.recoveringDictationID != nil || appState.activeAudioImportCount > 0)
                                    }
                                }
                                if expandedID == record.id {
                                    Text(record.failureMessage)
                                        .font(TranscriberTheme.caption())
                                        .foregroundStyle(TranscriberTheme.textSecondary)
                                    if let partial = record.partialTranscript {
                                        Text("Available transcript (may be incomplete)")
                                            .font(TranscriberTheme.caption())
                                        Text(partial).textSelection(.enabled)
                                    }
                                    MeetingRecordingPlayerView(recordingPath: controller.failedDictationAudioURL(record).path)
                                    Button("Show recording in Finder") { controller.revealFailedDictation(record) }
                                }
                            }
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.size.height
                    } action: { height in
                        contentHeight = height
                    }
                }
                .frame(height: min(contentHeight, rem(200)))
            }
            .font(TranscriberTheme.body())
            .padding(TranscriberTheme.spacing12)
            .background(TranscriberTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .confirmationDialog("Discard this failed recording?", isPresented: Binding(
                get: { pendingDiscard != nil }, set: { if !$0 { pendingDiscard = nil } }
            ), titleVisibility: .visible, presenting: pendingDiscard) { record in
                Button("Discard recording", role: .destructive) {
                    controller.discardFailedDictation(record)
                    pendingDiscard = nil
                }
            }
        }
    }
}
