// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Split Confirmation View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import MuesliCore

/// Confirms a stored recording split after a dry run showed the cuts and segment count.
struct MeetingSplitConfirmationView: View {
    let plan: MeetingSplitPlan
    let onCancel: () -> Void
    let onConfirm: () async -> Bool

    @State private var isApplying = false

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            VStack(alignment: .leading, spacing: rem(4)) {
                Text("Split recording?")
                    .font(MuesliTheme.title2())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text("This splits “\(plan.title)” into \(plan.segmentCount == 1 ? "1 meeting" : "\(plan.segmentCount) meetings") at its long silences. The original audio is kept, and you can undo after the split.")
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            MuesliCard {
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

            HStack(spacing: MuesliTheme.spacing12) {
                if isApplying {
                    ProgressView()
                        .controlSize(MuesliTheme.controlSize(.small))
                    Text("Splitting…")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                }

                Spacer()

                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(.muesli(.secondary))
                .disabled(isApplying)

                Button {
                    Task { await confirm() }
                } label: {
                    Text(isApplying ? "Splitting…" : "Split into \(plan.segmentCount)")
                        .font(MuesliTheme.font(size: 12, weight: .semibold))
                        .padding(.horizontal, MuesliTheme.spacing12)
                        .frame(minHeight: rem(28))
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.muesli(.primary))
                .disabled(isApplying)
            }
        }
        .padding(MuesliTheme.spacing24)
        .frame(width: rem(430))
        .background(MuesliTheme.backgroundBase)
        .interactiveDismissDisabled(isApplying)
    }

    private func previewRow(_ label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing12) {
            Text(label)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textSecondary)
            Spacer(minLength: 0)
            Text(value)
                .font(MuesliTheme.body())
                .foregroundStyle(MuesliTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, MuesliTheme.spacing8)
    }

    private func confirm() async {
        guard !isApplying else { return }
        isApplying = true
        _ = await onConfirm()
        isApplying = false
    }
}
