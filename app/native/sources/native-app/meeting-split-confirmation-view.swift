// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Confirmation View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

/// Confirms a stored recording split after a dry run showed the cuts and segment count.
struct MeetingSplitConfirmationView: View {
    let plan: MeetingSplitPlan
    let onCancel: () -> Void
    let onConfirm: () async -> Bool

    @State private var isApplying = false

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text("Split recording?")
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text("This splits “\(plan.title)” into \(plan.segmentCount == 1 ? "1 meeting" : "\(plan.segmentCount) meetings") at its long silences. The original audio is kept, and you can undo after the split.")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            TranscriberCard {
                VStack(alignment: .leading, spacing: 0) {
                    previewRow("Meetings after split", value: "\(plan.segmentCount)")
                    SettingsDivider()
                    previewRow("Cuts", value: plan.cuts.map(MeetingSplitService.clockString).joined(separator: ", "))
                    SettingsDivider()
                    previewRow(
                        "Transcript lines",
                        value: "\(plan.keptLineCount) stay, \(plan.movedLineCount) move to later meetings"
                    )
                }
            }

            HStack(spacing: TranscriberTheme.spacing12) {
                if isApplying {
                    ProgressView()
                        .controlSize(TranscriberTheme.controlSize(.small))
                    Text("Splitting…")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }

                Spacer()

                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(.transcriber(.secondary))
                .disabled(isApplying)

                Button {
                    Task { await confirm() }
                } label: {
                    Text(isApplying ? "Splitting…" : "Split into \(plan.segmentCount)")
                        .font(TranscriberTheme.captionSemibold())
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .frame(minHeight: rem(28))
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.transcriber(.primary))
                .disabled(isApplying)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(width: rem(430))
        .background(TranscriberTheme.backgroundBase)
        .interactiveDismissDisabled(isApplying)
    }

    private func previewRow(_ label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            Text(label)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
            Spacer(minLength: 0)
            Text(value)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, TranscriberTheme.spacing8)
    }

    private func confirm() async {
        guard !isApplying else { return }
        isApplying = true
        _ = await onConfirm()
        isApplying = false
    }
}
